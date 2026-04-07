-- ============================================
--   HOSPITAL PATIENT ANALYSIS
--   SQL Mini Project for Data Analytics
--   Tools: MySQL
-- ============================================


-- ============================================
-- PART 1: DATABASE & TABLE SETUP
-- ============================================

CREATE DATABASE IF NOT EXISTS hospital_analysis;
USE hospital_analysis;

-- Patients table
CREATE TABLE patients (
  patient_id   INT PRIMARY KEY,
  name         VARCHAR(100),
  age          INT,
  gender       VARCHAR(10),
  city         VARCHAR(50),
  blood_group  VARCHAR(5)
);

-- Doctors table
CREATE TABLE doctors (
  doctor_id    INT PRIMARY KEY,
  name         VARCHAR(100),
  department   VARCHAR(50),
  experience   INT
);

-- Admissions table
CREATE TABLE admissions (
  admission_id   INT PRIMARY KEY,
  patient_id     INT,
  doctor_id      INT,
  admit_date     DATE,
  discharge_date DATE,
  diagnosis      VARCHAR(100),
  bill_amount    DECIMAL(10,2),
  FOREIGN KEY (patient_id) REFERENCES patients(patient_id),
  FOREIGN KEY (doctor_id)  REFERENCES doctors(doctor_id)
);


-- ============================================
-- PART 2: INSERT SAMPLE DATA
-- ============================================

INSERT INTO patients VALUES
(1,  'Rahul Sharma',   35, 'Male',   'Mumbai',    'A+'),
(2,  'Priya Patel',    28, 'Female', 'Pune',      'B+'),
(3,  'Amit Singh',     45, 'Male',   'Delhi',     'O+'),
(4,  'Sneha Iyer',     32, 'Female', 'Chennai',   'AB+'),
(5,  'Raj Kumar',      60, 'Male',   'Mumbai',    'A-'),
(6,  'Neha Gupta',     22, 'Female', 'Pune',      'B-'),
(7,  'Vikram Joshi',   50, 'Male',   'Delhi',     'O-'),
(8,  'Anita Desai',    40, 'Female', 'Mumbai',    'A+'),
(9,  'Suresh Nair',    55, 'Male',   'Chennai',   'B+'),
(10, 'Kavya Reddy',    29, 'Female', 'Hyderabad', 'O+');

INSERT INTO doctors VALUES
(1, 'Dr. Mehta',   'Cardiology',   15),
(2, 'Dr. Sharma',  'Orthopedics',  10),
(3, 'Dr. Rao',     'Neurology',    20),
(4, 'Dr. Kapoor',  'General',       8),
(5, 'Dr. Verma',   'Cardiology',   12);

INSERT INTO admissions VALUES
(1,  1,  1, '2024-01-05', '2024-01-10', 'Heart Disease',   45000.00),
(2,  2,  2, '2024-01-08', '2024-01-12', 'Fracture',        22000.00),
(3,  3,  3, '2024-01-15', '2024-01-20', 'Migraine',        18000.00),
(4,  4,  4, '2024-01-18', '2024-01-21', 'Fever',            8000.00),
(5,  5,  1, '2024-02-01', '2024-02-08', 'Heart Disease',   52000.00),
(6,  6,  2, '2024-02-05', '2024-02-09', 'Fracture',        25000.00),
(7,  7,  3, '2024-02-10', '2024-02-18', 'Brain Stroke',    75000.00),
(8,  8,  5, '2024-02-14', '2024-02-18', 'Heart Disease',   48000.00),
(9,  9,  4, '2024-03-01', '2024-03-05', 'Diabetes',        15000.00),
(10, 10, 1, '2024-03-10', '2024-03-15', 'Heart Disease',   42000.00),
(11, 1,  5, '2024-03-20', '2024-03-25', 'Heart Disease',   50000.00),
(12, 3,  2, '2024-04-01', '2024-04-07', 'Knee Pain',       30000.00);


-- ============================================
-- PART 3: ANALYTICAL QUERIES
-- ============================================

-- -------------------------------------------
-- Q1. Total patients admitted per month
-- Business use: track busy months for resource planning
-- -------------------------------------------
SELECT DATE_FORMAT(admit_date, '%Y-%m') AS month,
       COUNT(*) AS total_admissions
FROM admissions
GROUP BY month
ORDER BY month;


-- -------------------------------------------
-- Q2. Most common diagnosis
-- Business use: identify which diseases need most resources
-- -------------------------------------------
SELECT diagnosis,
       COUNT(*) AS total_cases,
       ROUND(COUNT(*) * 100.0 / (SELECT COUNT(*) FROM admissions), 1) AS percentage
FROM admissions
GROUP BY diagnosis
ORDER BY total_cases DESC;


-- -------------------------------------------
-- Q3. Average hospital stay per diagnosis (in days)
-- Business use: estimate bed occupancy per disease
-- -------------------------------------------
SELECT diagnosis,
       ROUND(AVG(DATEDIFF(discharge_date, admit_date)), 1) AS avg_stay_days,
       MAX(DATEDIFF(discharge_date, admit_date)) AS max_stay,
       MIN(DATEDIFF(discharge_date, admit_date)) AS min_stay
FROM admissions
GROUP BY diagnosis
ORDER BY avg_stay_days DESC;


-- -------------------------------------------
-- Q4. Top 3 highest revenue generating doctors
-- Business use: identify top performing doctors
-- -------------------------------------------
WITH doctor_revenue AS (
  SELECT d.name AS doctor_name,
         d.department,
         SUM(a.bill_amount) AS total_revenue,
         COUNT(*) AS total_patients,
         DENSE_RANK() OVER (ORDER BY SUM(a.bill_amount) DESC) AS rnk
  FROM admissions a
  JOIN doctors d ON a.doctor_id = d.doctor_id
  GROUP BY d.name, d.department
)
SELECT doctor_name, department, total_revenue, total_patients, rnk
FROM doctor_revenue
WHERE rnk <= 3;


-- -------------------------------------------
-- Q5. Readmission analysis — patients admitted more than once
-- Business use: identify high risk patients needing follow-up
-- -------------------------------------------
SELECT p.name, p.age, p.city,
       COUNT(a.admission_id) AS total_admissions,
       SUM(a.bill_amount)    AS total_bill
FROM patients p
JOIN admissions a ON p.patient_id = a.patient_id
GROUP BY p.patient_id, p.name, p.age, p.city
HAVING COUNT(a.admission_id) > 1
ORDER BY total_admissions DESC;


-- -------------------------------------------
-- Q6. Monthly revenue trend with growth %
-- Business use: track hospital financial performance
-- -------------------------------------------
WITH monthly AS (
  SELECT DATE_FORMAT(admit_date, '%Y-%m') AS month,
         SUM(bill_amount) AS revenue
  FROM admissions
  GROUP BY month
)
SELECT month, revenue,
       LAG(revenue) OVER (ORDER BY month) AS prev_month_revenue,
       ROUND((revenue - LAG(revenue) OVER (ORDER BY month))
         / LAG(revenue) OVER (ORDER BY month) * 100, 2) AS growth_pct
FROM monthly;


-- -------------------------------------------
-- Q7. Age group analysis of patients
-- Business use: understand patient demographics
-- -------------------------------------------
SELECT
  CASE
    WHEN age < 18              THEN 'Under 18'
    WHEN age BETWEEN 18 AND 35 THEN '18-35'
    WHEN age BETWEEN 36 AND 55 THEN '36-55'
    ELSE '55+'
  END AS age_group,
  COUNT(*) AS total_patients,
  ROUND(AVG(a.bill_amount), 2) AS avg_bill
FROM patients p
JOIN admissions a ON p.patient_id = a.patient_id
GROUP BY age_group
ORDER BY avg_bill DESC;


-- -------------------------------------------
-- Q8. Department wise revenue using window function
-- Business use: compare department performance
-- -------------------------------------------
SELECT DISTINCT
  d.department,
  SUM(a.bill_amount) OVER (PARTITION BY d.department) AS dept_revenue,
  ROUND(SUM(a.bill_amount) OVER (PARTITION BY d.department) * 100.0
    / SUM(a.bill_amount) OVER (), 1) AS revenue_share_pct
FROM admissions a
JOIN doctors d ON a.doctor_id = d.doctor_id
ORDER BY dept_revenue DESC;


-- ============================================
-- PART 4: BONUS QUERIES
-- ============================================

-- -------------------------------------------
-- B1. Gender wise total bill amount
-- -------------------------------------------
SELECT p.gender,
       COUNT(*) AS total_patients,
       SUM(a.bill_amount) AS total_revenue,
       ROUND(AVG(a.bill_amount), 2) AS avg_bill
FROM patients p
JOIN admissions a ON p.patient_id = a.patient_id
GROUP BY p.gender;


-- -------------------------------------------
-- B2. City wise patient count
-- -------------------------------------------
SELECT p.city,
       COUNT(DISTINCT p.patient_id) AS total_patients,
       SUM(a.bill_amount) AS total_revenue
FROM patients p
JOIN admissions a ON p.patient_id = a.patient_id
GROUP BY p.city
ORDER BY total_patients DESC;


-- -------------------------------------------
-- B3. Doctor with most experience per department
-- -------------------------------------------
WITH ranked_doctors AS (
  SELECT name, department, experience,
         RANK() OVER (PARTITION BY department ORDER BY experience DESC) AS rnk
  FROM doctors
)
SELECT name, department, experience
FROM ranked_doctors
WHERE rnk = 1;


-- -------------------------------------------
-- B4. Running total of revenue by admission date
-- -------------------------------------------
SELECT admit_date,
       bill_amount,
       SUM(bill_amount) OVER (ORDER BY admit_date) AS running_total_revenue
FROM admissions
ORDER BY admit_date;


-- ============================================
-- END OF PROJECT
-- ============================================
