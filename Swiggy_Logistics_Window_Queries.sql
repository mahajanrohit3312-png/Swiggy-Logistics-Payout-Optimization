USE swiggy_logistics_db;

WITH HourlyPayoutVelocity_CTE AS (
    SELECT 
        Delivery_person_ID,
        Order_Timestamp,
        Payout_Amount,
        
        -- 1. Trailing 1-Hour Total Rolling Cash Outflow per driver/hub
        SUM(Payout_Amount) OVER(
            PARTITION BY Delivery_person_ID
            ORDER BY Order_Timestamp ASC
            RANGE BETWEEN INTERVAL 1 HOUR PRECEDING AND CURRENT ROW
        ) AS Rolling_1Hr_Total_Payout,
        
        -- 2. Max Payout Single-Transaction Velocity within this 1-Hour frame
        MAX(Payout_Amount) OVER(
            PARTITION BY Delivery_person_ID
            ORDER BY Order_Timestamp ASC
            RANGE BETWEEN INTERVAL 1 HOUR PRECEDING AND CURRENT ROW
        ) AS Rolling_1Hr_Peak_Single_Payout

    FROM swiggy_logistics_db.cleaned_swiggy_logistics
)
SELECT 
    Delivery_person_ID,
    DATE_FORMAT(Order_Timestamp, '%Y-%m-%d %H:%i:%s') AS Transaction_Time,
    Payout_Amount,
    ROUND(Rolling_1Hr_Total_Payout, 2) AS Rolling_1Hr_Total_Payout,
    ROUND(Rolling_1Hr_Peak_Single_Payout, 2) AS Rolling_1Hr_Peak_Single_Payout
FROM HourlyPayoutVelocity_CTE
ORDER BY 
    Delivery_person_ID ASC, 
    Order_Timestamp ASC;
    
    WITH RawSequences_CTE AS (
    -- Step 1: Establish a continuous row sequence across all orders for each driver
    SELECT 
        Delivery_person_ID,
        DATE_FORMAT(Order_Timestamp, '%Y-%m-%d %H:%i:%s') AS Order_Time_Str,
        Delivery_person_Ratings,
        ROW_NUMBER() OVER(PARTITION BY Delivery_person_ID ORDER BY Order_Timestamp ASC) AS Global_Order_Seq
    FROM swiggy_logistics_db.cleaned_swiggy_logistics
),
FilterHighRatings_CTE AS (
    -- Step 2: Filter for high ratings and generate a dense sub-sequence
    SELECT 
        Delivery_person_ID,
        Order_Time_Str,
        Delivery_person_Ratings,
        Global_Order_Seq,
        ROW_NUMBER() OVER(PARTITION BY Delivery_person_ID ORDER BY Order_Time_Str ASC) AS High_Rating_Seq
    FROM RawSequences_CTE
    WHERE Delivery_person_Ratings >= 4.5
),
IslandAnchors_CTE AS (
    -- Step 3: Explicitly cast the unsigned window sequences as SIGNED integers to prevent Error 1690 out-of-range blocks
     SELECT 
        Delivery_person_ID,
        Order_Time_Str,
        Delivery_person_Ratings,
        (Global_Order_Seq - High_Rating_Seq) AS Island_Group_Anchor
    FROM FilterHighRatings_CTE
),
StreakDurations_CTE AS (
    -- Step 4: Group rows by their shared subtraction identifier to isolate continuous islands
    SELECT 
        Delivery_person_ID,
        MIN(Order_Time_Str) AS Streak_Started_At,
        MAX(Order_Time_Str) AS Streak_Ended_At,
        COUNT(*) AS Consecutive_High_Rating_Orders,
        ROUND(AVG(Delivery_person_Ratings), 2) AS Average_Streak_Rating
    FROM IslandAnchors_CTE
    GROUP BY Delivery_person_ID, Island_Group_Anchor
)
-- Step 5: Deliver final output for operations filtering for drivers with 3+ consecutive high-performance orders
SELECT 
    Delivery_person_ID,
    Streak_Started_At,
    Streak_Ended_At,
    Consecutive_High_Rating_Orders,
    Average_Streak_Rating
FROM StreakDurations_CTE
WHERE Consecutive_High_Rating_Orders >= 3
ORDER BY Consecutive_High_Rating_Orders DESC, Delivery_person_ID ASC;