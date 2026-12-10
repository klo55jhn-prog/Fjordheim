# Descarga la previsión horaria de Madrid (Open-Meteo) y la imprime en el formato del documento clima/madrid.
import json, subprocess, time
u=('https://api.open-meteo.com/v1/forecast?latitude=40.4168&longitude=-3.7038'
   '&hourly=temperature_2m,weather_code,cloud_cover,wind_speed_10m&timezone=Europe%2FMadrid&past_days=1&forecast_days=4')
raw=subprocess.run(['curl','-sS','--retry','3','--max-time','40',u],capture_output=True,text=True,check=True).stdout
d=json.loads(raw)['hourly']
print(json.dumps({'src':'open-meteo','at':int(time.time()*1000),'t':d['time'],'temp':d['temperature_2m'],
  'code':d['weather_code'],'cloud':d['cloud_cover'],'wind':d['wind_speed_10m']},separators=(',',':')))
