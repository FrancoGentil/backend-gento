from pydantic import BaseModel
from typing import Optional
from decimal import Decimal
from uuid import UUID
from datetime import datetime

# Este esquema define lo que le vamos a EXIGIR a la app de Flutter que nos envíe
# cuando quiera crear un producto nuevo.
class ProductoCrear(BaseModel):
    codigo_sku: str
    nombre: str
    precio_costo: Decimal
    precio_venta: Decimal
    stock_actual: int

# Este esquema define lo que la API le va a DEVOLVER a Flutter
class ProductoRespuesta(BaseModel):
    id: UUID
    codigo_sku: str
    nombre: str
    precio_costo: Decimal
    precio_venta: Decimal
    stock_actual: int
    activo: bool

    class Config:
        from_attributes = True # Esto le dice a Pydantic que sepa leer los modelos de SQLAlchemy

# --- ESQUEMAS PARA LOGIN ---

class LoginRequest(BaseModel):
    username: str
    password: str

class UsuarioResponse(BaseModel):
    id: UUID
    username: str
    rol: str
    activo: bool

    class Config:
        # Esto es clave: le permite a Pydantic leer directamente el objeto de SQLAlchemy
        from_attributes = True

# --- ESQUEMAS PARA CLIENTES ---

# Lo que le pedimos a Flutter al crear un cliente. 
# Nota: No le pedimos "saldo_actual" porque un cliente nuevo siempre arranca con saldo 0.
class ClienteCrear(BaseModel):
    nombre_completo: str
    documento: str
    direccion: Optional[str] = None
    saldo_actual: float = 0.0

# Lo que la API le devuelve a Flutter
class ClienteRespuesta(BaseModel):
    id: UUID
    nombre_completo: str
    documento: str
    direccion: Optional[str]
    saldo_actual: Decimal
    fecha_alta: datetime

    class Config:
        from_attributes = True

# --- ESQUEMAS PARA VENTAS ---

# Esto representa cada renglón del carrito de compras
class ItemVentaCrear(BaseModel):
    producto_id: UUID
    cantidad: int
    precio_unitario: Decimal  # <-- NUEVO: El precio final acordado con el cliente

# Esto es lo que nos manda Flutter cuando el vendedor toca "Confirmar Venta"
class VentaCrear(BaseModel):
    cliente_id: UUID
    usuario_id: UUID
    detalles: list[ItemVentaCrear]  
    observacion: Optional[str] = None  # <-- NUEVO: La nota logística opcional

# Lo que le respondemos al celular para confirmar que salió bien
class VentaRespuesta(BaseModel):
    id: UUID
    numero_comprobante: int
    total: Decimal
    estado: str
    observacion: Optional[str] = None

    class Config:
        from_attributes = True

# --- ESQUEMAS PARA REPORTES ---

class ReporteVendedor(BaseModel):
    usuario_id: UUID
    username: str
    cantidad_ventas: int
    total_recaudado: float