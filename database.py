import os
from sqlalchemy import create_engine
from sqlalchemy.orm import sessionmaker
from sqlalchemy.ext.declarative import declarative_base

# 1. Buscamos la URL en la nube. Si no la encuentra (porque estás en tu PC), usa la local.
URL_BASE_DATOS = os.getenv(
    "DATABASE_URL", 
    "postgresql://postgres:Mikemiamor2.0@localhost:5433/gento_srl_db"
)

# 2. Truco vital para que funcione en plataformas como Render o Railway
if URL_BASE_DATOS.startswith("postgres://"):
    URL_BASE_DATOS = URL_BASE_DATOS.replace("postgres://", "postgresql://", 1)

engine = create_engine(URL_BASE_DATOS)

SessionLocal = sessionmaker(autocommit=False, autoflush=False, bind=engine)

Base = declarative_base()