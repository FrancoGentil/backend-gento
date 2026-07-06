from fastapi import FastAPI, Depends, HTTPException, Response
from sqlalchemy.orm import Session
from database import engine, SessionLocal
import models
import schemas
from fpdf import FPDF 
import io 
from uuid import UUID
from fastapi.middleware.cors import CORSMiddleware

# 1. Creamos las tablas 
models.Base.metadata.create_all(bind=engine)

# 2. Inicializamos la API
app = FastAPI(title="API Control de Stock - Gento SRL")

# --- Configuración de CORS ---
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"], # Permite que cualquier celular/app se conecte
    allow_credentials=True,
    allow_methods=["*"], # Permite GET, POST, PUT, DELETE
    allow_headers=["*"],
)


# 3. Función para abrir y cerrar la conexión a la base de datos en cada petición
def get_db():
    db = SessionLocal()
    try:
        yield db
    finally:
        db.close()

# 4. Ruta de prueba 
@app.get("/")
def ruta_principal():
    return {"mensaje": "¡La API está funcionando y la base de datos conectada!"}

# 5. NUEVO ENDPOINT: Crear un producto
@app.post("/productos/", response_model=schemas.ProductoRespuesta)
def crear_producto(producto: schemas.ProductoCrear, db: Session = Depends(get_db)):
    # Convertimos los datos validados por Pydantic en un modelo de SQLAlchemy
    nuevo_producto = models.Producto(
        codigo_sku=producto.codigo_sku,
        nombre=producto.nombre,
        precio_costo=producto.precio_costo,
        precio_venta=producto.precio_venta,
        stock_actual=producto.stock_actual
    )
    
    # Lo agregamos a la sesión, guardamos (commit) y refrescamos para obtener el ID generado
    db.add(nuevo_producto)
    db.commit()
    db.refresh(nuevo_producto)
    
    return nuevo_producto

# 6. NUEVO ENDPOINT: Leer todos los productos
@app.get("/productos/", response_model=list[schemas.ProductoRespuesta])
def obtener_productos(db: Session = Depends(get_db)):
    # Le pedimos a SQLAlchemy que busque todos los productos donde 'activo' sea True
    productos = db.query(models.Producto).filter(models.Producto.activo == True).all()
    return productos

# 7. NUEVO ENDPOINT: Actualizar un producto existente (PUT)
@app.put("/productos/{producto_id}", response_model=schemas.ProductoRespuesta)
def actualizar_producto(producto_id: str, producto_actualizado: schemas.ProductoCrear, db: Session = Depends(get_db)):
    # 1. Buscamos el producto en la base de datos
    producto_db = db.query(models.Producto).filter(models.Producto.id == producto_id).first()
    
    if not producto_db:
        raise HTTPException(status_code=404, detail="Producto no encontrado")
    
    # 2. Actualizamos los campos con los datos validados por Pydantic
    producto_db.nombre = producto_actualizado.nombre
    producto_db.codigo_sku = producto_actualizado.codigo_sku
    producto_db.precio_costo = producto_actualizado.precio_costo
    producto_db.precio_venta = producto_actualizado.precio_venta
    producto_db.stock_actual = producto_actualizado.stock_actual
    
    # 3. Guardamos los cambios
    db.commit()
    db.refresh(producto_db)
    
    return producto_db


# 8. NUEVO ENDPOINT: Eliminar un producto (DELETE - Baja Lógica)
@app.delete("/productos/{producto_id}")
def eliminar_producto(producto_id: str, db: Session = Depends(get_db)):
    # 1. Buscamos el producto
    producto_db = db.query(models.Producto).filter(models.Producto.id == producto_id).first()
    
    if not producto_db:
        raise HTTPException(status_code=404, detail="Producto no encontrado")
    
    # 2. Hacemos una Baja Lógica (Lo ocultamos en vez de borrarlo físicamente)
    # Así no rompemos el historial si este producto ya se vendió alguna vez.
    producto_db.activo = False
    
    # 3. Guardamos los cambios
    db.commit()
    
    return {"mensaje": "Producto eliminado exitosamente"}

# --- RUTAS DE CLIENTES ---

# 7. NUEVO ENDPOINT: Crear un cliente
@app.post("/clientes/", response_model=schemas.ClienteRespuesta)
def crear_cliente(cliente: schemas.ClienteCrear, db: Session = Depends(get_db)):
    nuevo_cliente = models.Cliente(
        nombre_completo=cliente.nombre_completo,
        documento=cliente.documento,
        direccion=cliente.direccion,
        saldo_actual=cliente.saldo_actual
    )
    db.add(nuevo_cliente)
    db.commit()
    db.refresh(nuevo_cliente)
    return nuevo_cliente

# 8. NUEVO ENDPOINT: Leer todos los clientes
@app.get("/clientes/", response_model=list[schemas.ClienteRespuesta])
def obtener_clientes(db: Session = Depends(get_db)):
    clientes = db.query(models.Cliente).all()
    return clientes

# --- RUTAS DE CLIENTES FALTANTES ---

# 10. NUEVO ENDPOINT: Actualizar un cliente existente (PUT)
@app.put("/clientes/{cliente_id}", response_model=schemas.ClienteRespuesta)
def actualizar_cliente(cliente_id: str, cliente_actualizado: schemas.ClienteCrear, db: Session = Depends(get_db)):
    # 1. Buscamos el cliente por su ID
    cliente_db = db.query(models.Cliente).filter(models.Cliente.id == cliente_id).first()
    
    if not cliente_db:
        raise HTTPException(status_code=404, detail="Cliente no encontrado")
    
    # 2. Actualizamos los datos
    cliente_db.nombre_completo = cliente_actualizado.nombre_completo
    cliente_db.documento = cliente_actualizado.documento
    cliente_db.direccion = cliente_actualizado.direccion
    cliente_db.saldo_actual = cliente_actualizado.saldo_actual
    
    # 3. Guardamos los cambios en PostgreSQL
    db.commit()
    db.refresh(cliente_db)
    
    return cliente_db


# 11. NUEVO ENDPOINT: Eliminar un cliente (DELETE)
@app.delete("/clientes/{cliente_id}")
def eliminar_cliente(cliente_id: str, db: Session = Depends(get_db)):
    # 1. Buscamos el cliente
    cliente_db = db.query(models.Cliente).filter(models.Cliente.id == cliente_id).first()
    
    if not cliente_db:
        raise HTTPException(status_code=404, detail="Cliente no encontrado")
    
    # 2. Eliminación física 
    db.delete(cliente_db)
    db.commit()
    
    return {"mensaje": "Cliente eliminado del sistema"}

# --- RUTAS DE VENTAS ---

# 9. NUEVO ENDPOINT: Registrar una venta completa
@app.post("/ventas/", response_model=schemas.VentaRespuesta)
def registrar_venta(venta: schemas.VentaCrear, db: Session = Depends(get_db)):
    # 1. Verificar que el cliente existe
    cliente = db.query(models.Cliente).filter(models.Cliente.id == venta.cliente_id).first()
    if not cliente:
        raise HTTPException(status_code=404, detail="Cliente no encontrado")

    total_venta = 0
    detalles_a_guardar = []

    # 2. Procesar cada producto que viene en el carrito
    for item in venta.detalles:
        producto = db.query(models.Producto).filter(models.Producto.id == item.producto_id).first()
        
        if not producto:
            raise HTTPException(status_code=404, detail=f"Producto no encontrado")
            
        if producto.stock_actual < item.cantidad:
            raise HTTPException(status_code=400, detail=f"Stock insuficiente para {producto.nombre}. Quedan {producto.stock_actual}")

        # Calcular el costo de esta línea usando el PRECIO NEGOCIADO, no el de catálogo
        subtotal = item.precio_unitario * item.cantidad
        total_venta += subtotal
        producto.stock_actual -= item.cantidad

        # Congelar el precio histórico en el detalle
        detalle = models.DetalleVenta(
            producto_id=producto.id,
            cantidad=item.cantidad,
            precio_unitario=item.precio_unitario, # <--- Guardamos el precio modificado
        )
        detalles_a_guardar.append(detalle)

    # 3. Sumarle el total de la compra a la deuda del cliente
    cliente.saldo_actual += total_venta

    # 4. Crear la cabecera de la factura
    
    # --- NUEVA LÓGICA PARA EL NÚMERO DE COMPROBANTE ---
    ultima_venta = db.query(models.Venta).order_by(models.Venta.numero_comprobante.desc()).first()
    
    if ultima_venta:
        nuevo_numero = ultima_venta.numero_comprobante + 1
    else:
        nuevo_numero = 1
    # --------------------------------------------------

    nueva_venta = models.Venta(
        numero_comprobante=nuevo_numero,
        cliente_id=venta.cliente_id,
        usuario_id=venta.usuario_id,
        total=total_venta,
        estado="COMPLETADA",
        observacion=venta.observacion # <--- Guardamos la nota logística enviada por Flutter
    )
    db.add(nueva_venta)
    db.flush() # Esto guarda temporalmente para generar el ID de la venta
    
    # 5. Atar los detalles a la venta nueva
    for det in detalles_a_guardar:
        det.venta_id = nueva_venta.id
        db.add(det)

    # 6. El momento de la verdad: Guardar TODO junto en la base de datos
    db.commit()
    db.refresh(nueva_venta)

    return nueva_venta

# --- HISTORIAL DE VENTAS POR CLIENTE ---

@app.get("/clientes/{cliente_id}/ventas", response_model=list[schemas.VentaRespuesta])
def obtener_ventas_cliente(cliente_id: str, db: Session = Depends(get_db)):
    # 1. Verificamos si el cliente existe 
    cliente = db.query(models.Cliente).filter(models.Cliente.id == cliente_id).first()
    if not cliente:
        raise HTTPException(status_code=404, detail="Cliente no encontrado")
    
    # 2. Buscamos todas sus ventas ordenadas por fecha descendente (las más nuevas primero)
    ventas = db.query(models.Venta).filter(
        models.Venta.cliente_id == cliente_id
    ).order_by(models.Venta.fecha_venta.desc()).all()
    
    return ventas

# 10. NUEVO ENDPOINT: Generar comprobante PDF de una venta
@app.get("/ventas/{venta_id}/pdf")
def generar_pdf_venta(venta_id: UUID, db: Session = Depends(get_db)):
    venta = db.query(models.Venta).filter(models.Venta.id == venta_id).first()
    if not venta:
        raise HTTPException(status_code=404, detail="Venta no encontrada")

    pdf = FPDF()
    pdf.add_page()
    
    # --- 1. DEFINIMOS LAS VARIABLES GLOBALES ---
    mitad_hoja = 148.5
    nro_formateado = str(venta.numero_comprobante).zfill(5)

    # --- 2. INDICACIONES PARA DIBUJAR EL COMPROBANTE ---
    def dibujar_comprobante(y_inicio, titulo_copia):
        pdf.set_y(y_inicio) 
        
        # Encabezado
        pdf.set_font("Arial", "B", 14)
        pdf.cell(190, 10, f"GENTO SRL - {titulo_copia}", ln=True, align="C")
        pdf.set_font("Arial", "", 10)
        pdf.cell(190, 5, f"Orden Nro: {nro_formateado}", ln=True, align="R")
        pdf.ln(2)
        
        # Datos del Cliente y Entrega
        pdf.set_fill_color(240, 240, 240)
        pdf.set_font("Arial", "B", 10)
        pdf.cell(190, 7, " DATOS DEL CLIENTE Y ENTREGA", ln=True, fill=True)
        pdf.set_font("Arial", "", 10)
        pdf.cell(95, 7, f"Nombre: {venta.cliente.nombre_completo}")
        pdf.cell(95, 7, f"Fecha: {venta.fecha_venta.strftime('%d/%m/%Y %H:%M')}", ln=True)
        pdf.cell(95, 7, f"Documento: {venta.cliente.documento}")
        
        # Dirección
        direccion_cliente = venta.cliente.direccion if venta.cliente.direccion else "No especificada"
        pdf.cell(95, 7, f"Direccion: {direccion_cliente}", ln=True)
        pdf.ln(5)

        # Tabla de Productos
        pdf.set_font("Arial", "B", 10)
        pdf.cell(100, 8, " Detalle Producto", border=1)
        pdf.cell(30, 8, "Cant.", border=1, align="C")
        pdf.cell(30, 8, "P. Unit", border=1, align="C")
        pdf.cell(30, 8, "Subtotal", border=1, align="C", ln=True)

        pdf.set_font("Arial", "", 10)
        for detalle in venta.detalles:
            subtotal_item = detalle.cantidad * detalle.precio_unitario
            pdf.cell(100, 8, f" {detalle.producto.nombre}", border=1)
            pdf.cell(30, 8, f"{detalle.cantidad}", border=1, align="C")
            pdf.cell(30, 8, f"${detalle.precio_unitario:,.2f}", border=1, align="C")
            pdf.cell(30, 8, f"${subtotal_item:,.2f}", border=1, align="C", ln=True)

        # Total
        pdf.set_font("Arial", "B", 11)
        pdf.cell(160, 10, "TOTAL:", align="R")
        pdf.cell(30, 10, f"${venta.total:,.2f}", align="C", ln=True)

    
    # Dibujamos el ORIGINAL (Margen superior de 10mm)
    dibujar_comprobante(10, "ORIGINAL")
    
    # Dibujamos la LÍNEA DE CORTE en la mitad exacta
    pdf.set_y(mitad_hoja)
    pdf.set_font("Arial", "I", 8)
    pdf.cell(190, 5, "- - - - - - - - - - - - - - - - - - - - - - - - Corte aqui - - - - - - - - - - - - - - - - - - - - - - - -", ln=True, align="C")

    # Dibujamos el DUPLICADO (Margen de 10mm desde la mitad)
    dibujar_comprobante(mitad_hoja + 10, "DUPLICADO")

    # --- 4. EXPORTAMOS EL PDF ---
    pdf_output = bytes(pdf.output())
    return Response(
        content=pdf_output, 
        media_type="application/pdf",
        headers={"Content-Disposition": f"attachment; filename=venta_{nro_formateado}.pdf"}
    )

# --- RUTA DE SEGURIDAD Y LOGIN ---

@app.post("/login", response_model=schemas.UsuarioResponse)
def login(datos: schemas.LoginRequest, db: Session = Depends(get_db)):
    # 1. Buscamos al usuario en la base de datos filtrando por el username
    usuario_db = db.query(models.Usuario).filter(models.Usuario.username == datos.username).first()
    
    # 2. Validaciones de seguridad escalonadas
    if not usuario_db:
        # Error 404: No se encontró el usuario
        raise HTTPException(status_code=404, detail="El usuario no existe")
    
    # Comparamos la contraseña. 
    if usuario_db.password_hash != datos.password:
        # Error 401: No autorizado (credenciales inválidas)
        raise HTTPException(status_code=401, detail="Contraseña incorrecta")
    
    if not usuario_db.activo:
        # Error 403: Prohibido (el usuario existe pero fue dado de baja)
        raise HTTPException(status_code=403, detail="El usuario está desactivado")
    
    # 3. Si pasó todas las barreras de seguridad, devolvemos el perfil
    return usuario_db

# --- MÓDULO DE REPORTES (ADMINISTRADORES) ---

@app.get("/reportes/vendedores", response_model=list[schemas.ReporteVendedor])
def reporte_vendedores(db: Session = Depends(get_db)):
    # 1. Traemos a todos los usuarios/vendedores del sistema
    usuarios = db.query(models.Usuario).all()
    
    lista_reporte = []
    
    # 2. Recorremos uno por uno para calcular sus métricas
    for u in usuarios:
        # Buscamos todas las ventas que tengan el ID de este usuario específico
        ventas_usuario = db.query(models.Venta).filter(models.Venta.usuario_id == u.id).all()
        
        # Calculamos la cantidad de operaciones
        cantidad = len(ventas_usuario)
        
        # Sumamos el total de plata que generó. 
        # Si no tiene ventas, sumamos 0.0 para que no tire error.
        total_dinero = sum(venta.total for venta in ventas_usuario)
        
        # 3. Armamos el paquete de datos para este vendedor
        resumen = {
            "usuario_id": str(u.id),
            "username": u.username,
            "cantidad_ventas": cantidad,
            "total_recaudado": float(total_dinero)
        }
        
        lista_reporte.append(resumen)
        
    return lista_reporte