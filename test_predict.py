import requests
import json

url = "http://127.0.0.1:5000/predict"
data = {
    "hemoglobin": 17.5,
    "red_blood_cells": 4.8,
    "white_blood_cells": 8.0,
    "platelets": 283.4,
    "mean_corpuscular_volume": 66.7,
    "glucose": 102.3,
    "cholesterol": 141.5,
    "triglycerides": 50.0,
    "creatinine": 1.28,
    "urea": 37.1,
    "c_reactive_protein": 0.1,
    "blood_pressure": 147.1,
    "heart_rate": 108.4,
    "bmi": 19.0,
    "sodium": 141.7,
    "potassium": 4.5,
    "calcium": 8.5
}

response = requests.post(url, json=data)
print("Status Code:", response.status_code)
print("Response:", json.dumps(response.json(), indent=2))
