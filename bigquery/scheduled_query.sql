CREATE OR REPLACE PROCEDURE weather_dwh.run_weather_merge()
BEGIN

  -- 1️⃣ MERGE FROM RAW (EXTERNAL) INTO STAGING
  MERGE weather_dwh.weather_stg T
  USING (
    SELECT
      raw.city,
      TIMESTAMP(ts) AS observation_time,
      temp AS temperature,
      hum AS humidity,
      wind AS windspeed,
      pres AS pressure,
      TIMESTAMP(raw.ingestion_ts) AS ingestion_ts
    FROM `weather_dwh.weather_src_ext` raw,
    UNNEST(raw.hourly.time) AS ts WITH OFFSET pos
    -- We use the offset to ensure we align the correct index across arrays
    JOIN UNNEST(raw.hourly.temperature_2m) AS temp WITH OFFSET pos2 ON pos = pos2
    JOIN UNNEST(raw.hourly.relativehumidity_2m) AS hum WITH OFFSET pos3 ON pos = pos3
    JOIN UNNEST(raw.hourly.windspeed_10m) AS wind WITH OFFSET pos4 ON pos = pos4
    JOIN UNNEST(raw.hourly.pressure_msl) AS pres WITH OFFSET pos5 ON pos = pos5
  ) S
  ON T.city = S.city 
     AND T.observation_time = S.observation_time
  WHEN NOT MATCHED THEN
    INSERT (city, observation_time, temperature, humidity, windspeed, pressure, ingestion_ts)
    VALUES (city, observation_time, temperature, humidity, windspeed, pressure, ingestion_ts);

  -- 2️⃣ MERGE FROM STAGING INTO SERVICE (SRV)
  MERGE weather_dwh.weather_srv T
  USING (
    SELECT
      city,
      observation_time,
      AVG(temperature) AS avg_temp,
      MAX(windspeed) AS max_wind,
      AVG(humidity) AS avg_humidity
    FROM weather_dwh.weather_stg
    GROUP BY 1, 2
  ) S
  ON T.city = S.city 
     AND T.observation_time = S.observation_time
  WHEN MATCHED THEN
    UPDATE SET
      avg_temp = S.avg_temp,
      max_wind = S.max_wind,
      avg_humidity = S.avg_humidity
  WHEN NOT MATCHED THEN
    INSERT (city, observation_time, avg_temp, max_wind, avg_humidity)
    VALUES (city, observation_time, avg_temp, max_wind, avg_humidity);

END;