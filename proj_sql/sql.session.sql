-- Create company_dim table with primary key
CREATE TABLE public.company_dim
(
    company_id INT PRIMARY KEY,
    name TEXT,
    link TEXT,
    link_google TEXT,
    thumbnail TEXT
);

-- Create skills_dim table with primary key
CREATE TABLE public.skills_dim
(
    skill_id INT PRIMARY KEY,
    skills TEXT,
    type TEXT
);

-- Create job_postings_fact table with primary key
CREATE TABLE public.job_postings_fact
(
    job_id INT PRIMARY KEY,
    company_id INT,
    job_title_short VARCHAR(255),
    job_title TEXT,
    job_location TEXT,
    job_via TEXT,
    job_schedule_type TEXT,
    job_work_from_home BOOLEAN,
    search_location TEXT,
    job_posted_date TIMESTAMP,
    job_no_degree_mention BOOLEAN,
    job_health_insurance BOOLEAN,
    job_country TEXT,
    salary_rate TEXT,
    salary_year_avg NUMERIC,
    salary_hour_avg NUMERIC,
    FOREIGN KEY (company_id) REFERENCES public.company_dim (company_id)
);

-- Create skills_job_dim table with a composite primary key and foreign keys
CREATE TABLE public.skills_job_dim
(
    job_id INT,
    skill_id INT,
    PRIMARY KEY (job_id, skill_id),
    FOREIGN KEY (job_id) REFERENCES public.job_postings_fact (job_id),
    FOREIGN KEY (skill_id) REFERENCES public.skills_dim (skill_id)
);

-- Set ownership of the tables to the postgres user
ALTER TABLE public.company_dim OWNER to postgres;
ALTER TABLE public.skills_dim OWNER to postgres;
ALTER TABLE public.job_postings_fact OWNER to postgres;
ALTER TABLE public.skills_job_dim OWNER to postgres;

-- Create indexes on foreign key columns for better performance
CREATE INDEX idx_company_id ON public.job_postings_fact (company_id); 

CREATE INDEX idx_skill_id ON public.skills_job_dim (skill_id);
CREATE INDEX idx_job_id ON public.skills_job_dim (job_id);

SELECT * FROM company_dim
lIMIT 5; 

SELECT '2023-02-19' ::date;

SELECT 
    job_title_short title,
    job_location location,
    job_posted_date AT TIME ZONE 'UTC' AT TIME ZONE 'EST' posted_timestamp
FROM 
    job_postings_fact;
    
SELECT
    job_schedule_type,
    AVG(salary_year_avg) AS average_salary,
    AVG(salary_hour_avg) AS average_hourly_wage
FROM 
    job_postings_fact
WHERE 
    (job_posted_date >= '2023-06-01'::date)
GROUP BY 
    job_schedule_type;


CREATE TABLE january_jobs AS
    SELECT *
    FROM job_postings_fact
    WHERE EXTRACT(MONTH FROM job_posted_date) = 1; --January  

CREATE TABLE february_jobs AS
    SELECT *
    FROM job_postings_fact
    WHERE EXTRACT(MONTH FROM job_posted_date) = 2; --February           

CREATE TABLE march_jobs AS
    SELECT *
    FROM job_postings_fact
    WHERE EXTRACT(MONTH FROM job_posted_date) = 3; --March

SELECT 
    job_posted_date,
FROM
    january_jobs;


SELECT 
    COUNT(job_id) AS number_of_jobs,
    CASE
        WHEN job_location = 'Anywhere' THEN 'Remote'
        WHEN job_location = 'New York, NY' THEN 'Local'
        ELSE 'On-site'
    END AS location_category
FROM
    job_postings_fact
WHERE
    job_title_short = 'Data Analyst'
GROUP BY
    location_category;

--case expression to categorize salaries for Data Analyst job titles
SELECT
    job_title,
    salary_year_avg,
    CASE
        WHEN salary_year_avg >= 100000 THEN 'High Salary'
        WHEN salary_year_avg >= 60000 THEN 'Standard Salary'
        ELSE 'Low Salary'
    END AS salary_category
FROM job_postings_fact
WHERE job_title_short = 'Data Analyst' 
    AND salary_year_avg IS NOT NULL
ORDER BY salary_year_avg DESC;

--Subquery  
SELECT *
FROM ( --querry start
    SELECT *
    FROM job_postings_fact
    WHERE EXTRACT(MONTH FROM job_posted_date) = 1
) AS january_jobs--query end 

--CTE
WITH january_jobs AS ( --CTE Starts
    SELECT *
    FROM job_postings_fact
    WHERE EXTRACT(MONTH FROM job_posted_date) = 1
) --CTE Ends
SELECT * FROM january_jobs;


SELECT
    name AS company_name,
    company_id
FROM
    company_dim
WHERE
    company_id IN (
        SELECT company_id
        FROM job_postings_fact
        WHERE job_no_degree_mention = true
        ORDER BY company_id
    );


---CTE
WITH company_job_counts AS (
    SELECT
        company_id,
        COUNT(*) as job_count
    FROM
        job_postings_fact
    GROUP BY
        company_id
)
SELECT
    company_dim.name AS company_name,
    company_job_counts.job_count
FROM
    company_dim
LEFT JOIN company_job_counts ON company_job_counts.company_id =  company_dim.company_id

SELECT company_job_counts
From job_postings_fact

--subquery for top 5 skills, sind the skill id with highest count in the skills_job_dim table, then join with skills_dim to get the skill name
SELECT
    skills_dim.skills,
    top_skills.skill_count
FROM
    skills_dim
JOIN (
    SELECT
        skill_id,
        COUNT(*) AS skill_count
    FROM
        skills_job_dim
    GROUP BY
        skill_id
    ORDER BY
        skill_count DESC
    LIMIT 5
) AS top_skills
ON skills_dim.skill_id = top_skills.skill_id;

SELECT 
    AVG(salary_year_avg) average_salary  --STEP 2: Calculate average salary for remote jobs
FROM 
    job_postings_fact  
WHERE 
    job_work_from_home  = TRUE --STEP 1: Filter for remote 
AND salary_year_avg IS NOT NULL; 

'Determine the size category ('Small', 'Medium', or 'Large') for each company by first identifying the number of job postings they have. Use a subquery to calculate the total job postings per company. A company is considered 'Small' if it has less than 10 job postings, 'Medium' if the
number of job postings is between 10 and 50, and 'Large' if it has more than 50 job postings. Implement a subquery to aggregate job counts per company before classifying them based on size.'

SELECT
    company_id,
    job_count,
    CASE
        WHEN job_count < 10 THEN 'small'
        WHEN job_count BETWEEN 10 AND 50 THEN 'medium'
        ELSE 'large'
    END AS company_size 
FROM (
    SELECT 
        company_id, 
        COUNT(*) AS job_count
    FROM 
        job_postings_fact
    GROUP BY 
        company_id
    ORDER BY 
        company_id 
) AS company_job;

/*
find the count of remote job postings per skill
    - Display the top 5 skills by their demand in remote jobs
    - Include skill ID, name, and count of postings requiring the skill */  

WITH remote_job_counts AS (
    SELECT
        skill_id,
        COUNT(*) AS skill_count
    FROM
        skills_job_dim skill_for_job
    INNER JOIN job_postings_fact job ON skill_for_job.job_id = job.job_id
    WHERE job.job_work_from_home = TRUE
    GROUP BY skill_id
)
SELECT
    skills.skill_id,
    skills skill_name,
    skill_count
FROM
    remote_job_counts
INNER JOIN skills_dim skills ON remote_job_counts.skill_id = skills.skill_id

--LEFT JOIN
SELECT
    job.job_id,
    company.name
FROM job_postings_fact job
LEFT JOIN company_dim company --contains all records from the left table and matching records from the right table,
--NULLs for non-matching records from the right table
ON job.company_id = company.company_id;

--RIGHT JOIN
SELECT
    job.job_id,
    company.name
FROM job_postings_fact job
RIGHT JOIN company_dim company --contains all records from the right table and matching records from the left table, 
--NULLs for non-matching records from the left table
ON job.company_id = company.company_id;

--INNER JOIN
SELECT
    job.job_id,
    company.name
FROM job_postings_fact job
INNER JOIN company_dim company --contains only matching records from both tables
--NO NULL as non matching records are not included
ON job.company_id = company.company_id;

--FULL OUTER JOIN
SELECT
    job.job_id,
    company.name
FROM job_postings_fact job
FULL OUTER JOIN company_dim company --contains all records from both tables
--NULLs for non-matching records from both tables
ON job.company_id = company.company_id;