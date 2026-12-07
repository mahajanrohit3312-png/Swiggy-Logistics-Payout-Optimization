# Swiggy Regional Logistics & Payout Optimization Study

### Business Problem
1. **Cash Outflow Volatility:** Decentralized delivery hubs experience massive hourly payout spikes during peak hours and bad weather, risking sudden credit freezes or idle cash lockups.
2. **Driver Fleet Churn:** Tracking continuous high-rating order streaks across sporadic logs is complex, delaying automated retention bonuses.

### 🛠️ Tech Stack & Architecture
* **Python (Pandas & NumPy):** Cleaned raw logistics logs, imputed missing metrics, and engineered variable payout matrices based on traffic and weather surges.
* **MySQL (Advanced Window Functions):** 
  * Built a rolling 1-hour cash velocity speedometer using `RANGE BETWEEN INTERVAL 1 HOUR PRECEDING AND CURRENT ROW`.
  * Isolated continuous driver performance streaks (`Rating >= 4.5`) using multi-pass CTEs and **Gaps & Islands** `ROW_NUMBER()` logic.
* **Power BI:** Designed a Star Schema data model (`Dim_Drivers`) feeding a single-page executive summary dashboard.

### 📊 Executive Dashboard Preview
![Swiggy Dashboard](Swiggy_Logistics_Payout_Dashboard.png)
