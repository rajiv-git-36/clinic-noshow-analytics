# Clinic Appointment No-Show & Scheduling Efficiency Analysis

An end-to-end **PostgreSQL + Power BI** operational analytics project examining **~110.5K medical appointments** to identify scheduling drivers of missed visits, uncover data traps in reminder reporting, and highlight high-priority patient and clinic segments.

---

## 1. Business Problem
Roughly **1 in 5 booked appointments** ends in a no-show (~22K missed visits), leading to idle clinical capacity, lost operational efficiency, and delayed care for other patients. This analysis addresses three core questions:
1. How do booking lead time and day of week affect no-show rates?
2. Do SMS reminders actually reduce missed appointments once booking lead time is accounted for?
3. Which age groups, patient profiles, and high-volume neighborhoods experience the highest no-show rates?

---

## 2. Tech Stack & Project Structure
* **Database & SQL Analysis:** PostgreSQL (CTEs, window functions, `CASE` bucketing, analytical views)
* **Dashboarding & DAX:** Power BI Desktop (DAX measures, calculated columns, dropdown slicers, visual-level Top N and volume filters)
* **Dataset:** [Medical Appointment No Shows (Kaggle)](https://www.kaggle.com/datasets/joniarroba/noshowappointments)

```text
clinic-noshow-analytics/
├── data/                    # Raw & cleaned CSV files (excluded via .gitignore)
├── sql/
│   └── noshow_analysis.sql
├── powerbi/
│   └── clinic_dashboard.pbix
├── images/
│   ├── page1.png
│   └── page2.png
└── README.md