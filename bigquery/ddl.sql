
CREATE SCHEMA IF NOT EXISTS weather_dwh;



CREATE OR REPLACE EXTERNAL TABLE weather_dwh.weather_src_ext
WITH CONNECTION `us.gcs`
OPTIONS (
  format = 'JSON',
  uris = ['gs://weather-raw-main/weather/raw/*/*.json']
);


CREATE TABLE IF NOT EXISTS weather_dwh.weather_stg (
  CREATE SCHEMA IF NOT EXISTS weather_dwh;


  CREATE OR REPLACE EXTERNAL TABLE weather_dwh.weather_src_ext
  WITH CONNECTION `us.gcs`
  OPTIONS (
    format = 'JSON',
    uris = ['gs://weather-raw-main/weather/raw/*/*.json']
  );


  CREATE TABLE IF NOT EXISTS weather_dwh.weather_stg (
    city STRING,
    observation_time TIMESTAMP,
    temperature FLOAT64,
    humidity INT64,
    windspeed FLOAT64,
    pressure FLOAT64,
    ingestion_ts TIMESTAMP
  )
  PARTITION BY DATE(observation_time);


  CREATE TABLE IF NOT EXISTS weather_dwh.weather_srv (
    city STRING,
    observation_time TIMESTAMP,
    avg_temp FLOAT64,
    max_wind FLOAT64,
    avg_humidity FLOAT64
  )
  PARTITION BY DATE(observation_time);
