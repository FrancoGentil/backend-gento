import uuid
import enum
from datetime import datetime, timezone
from sqlalchemy import Column, String, Integer, Numeric, Boolean, ForeignKey, DateTime, Enum, CheckConstraint
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.orm import declarative_base, relationship

Base = declarative_base()

# Definimos los roles de forma estricta
class RolUsuario(enum.Enum):
    ADMIN = "ADMIN"
    VENDEDOR = "VENDEDOR"

class Usuario(Base):
    __tablename__ = "usuarios"

    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    username = Column(String(50), unique=True, nullable=False, index=True)
    password_hash = Column(String(255), nullable=False) 
    rol = Column(Enum(RolUsuario), nullable=False, default=RolUsuario.VENDEDOR)
    activo = Column(Boolean, default=True)

    # Relaciones
    ventas = relationship("Venta", back_populates="vendedor")

class Cliente(Base):
    __tablename__ = "clientes"

    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    nombre_completo = Column(String(100), nullable=False)
    documento = Column(String(20), unique=True, nullable=False, index=True)
    direccion = Column(String(255), nullable=True)
    # Saldo: representa el estado de cuenta. Positivo puede ser deuda, negativo a favor 
    saldo_actual = Column(Numeric(10, 2), default=0.00, nullable=False)
    fecha_alta = Column(DateTime, default=lambda: datetime.now(timezone.utc))

    # Relaciones
    ventas = relationship("Venta", back_populates="cliente")

class Producto(Base):
    __tablename__ = "productos"

    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    codigo_sku = Column(String(50), unique=True, nullable=False, index=True)
    nombre = Column(String(150), nullable=False)
    precio_costo = Column(Numeric(10, 2), nullable=False)
    precio_venta = Column(Numeric(10, 2), nullable=False)
    stock_actual = Column(Integer, nullable=False, default=0)
    activo = Column(Boolean, default=True)

    # Restricción a nivel de BD para que el stock nunca baje de cero por error de la API
    __table_args__ = (
        CheckConstraint('stock_actual >= 0', name='check_stock_positivo'),
    )

class Venta(Base):
    __tablename__ = "ventas"

    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    numero_comprobante = Column(Integer, autoincrement=True, unique=True, nullable=False)
    cliente_id = Column(UUID(as_uuid=True), ForeignKey("clientes.id"), nullable=False)
    usuario_id = Column(UUID(as_uuid=True), ForeignKey("usuarios.id"), nullable=False)
    fecha_venta = Column(DateTime, default=lambda: datetime.now(timezone.utc))
    total = Column(Numeric(10, 2), nullable=False)
    estado = Column(String(20), default="COMPLETADA") # Puede ser COMPLETADA o ANULADA
    observacion = Column(String, nullable=True)

    # Relaciones
    cliente = relationship("Cliente", back_populates="ventas")
    vendedor = relationship("Usuario", back_populates="ventas")
    detalles = relationship("DetalleVenta", back_populates="venta", cascade="all, delete-orphan")

class DetalleVenta(Base):
    __tablename__ = "detalle_ventas"

    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    venta_id = Column(UUID(as_uuid=True), ForeignKey("ventas.id"), nullable=False)
    producto_id = Column(UUID(as_uuid=True), ForeignKey("productos.id"), nullable=False)
    cantidad = Column(Integer, nullable=False)
    # Se guarda el precio al momento de la venta para que la contabilidad no se rompa
    precio_unitario = Column(Numeric(10, 2), nullable=False) 

    # Relaciones
    venta = relationship("Venta", back_populates="detalles")
    producto = relationship("Producto")
    
    __table_args__ = (
        CheckConstraint('cantidad > 0', name='check_cantidad_positiva'),
    )