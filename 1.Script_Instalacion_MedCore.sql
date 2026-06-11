/*******************************************************************************
   SCRIPT DE INSTALACIÓN: SISTEMA MEDCORE GLOBAL
   VERSIÓN: 1.0
   DESCRIPCIÓN: Creación de base de datos, tablas, vistas y procedimientos.
*******************************************************************************/

-- 1. CREACIÓN DE LA BASE DE DATOS
USE master;
GO
CREATE DATABASE DB_MedCore_Global;
GO
USE DB_MedCore_Global;
GO

-- 2. DEFINICIÓN DE TABLAS (DDL)
-- Bloque A: Seguridad y Catálogos (Roles, Permisos, Especialidades)
-- 1. Tabla de Roles
CREATE TABLE Roles (
    RolID INT PRIMARY KEY IDENTITY(1,1),
    NombreRol NVARCHAR(50) NOT NULL UNIQUE, 
    Estado BIT DEFAULT 1
);

-- 2. Tabla de Permisos (RBAC)
CREATE TABLE Permisos (
    PermisoID INT PRIMARY KEY IDENTITY(1,1),
    NombrePermiso NVARCHAR(100) NOT NULL UNIQUE, 
    Modulo NVARCHAR(50), 
    Estado BIT DEFAULT 1
);

-- 3. Tabla Intermedia Roles_Permisos
CREATE TABLE Roles_Permisos (
    RolID INT NOT NULL,
    PermisoID INT NOT NULL,
    PRIMARY KEY (RolID, PermisoID),
    FOREIGN KEY (RolID) REFERENCES Roles(RolID),
    FOREIGN KEY (PermisoID) REFERENCES Permisos(PermisoID)
);

-- 4. Especialidades Médicas
CREATE TABLE Especialidades (
    EspecialidadID INT PRIMARY KEY IDENTITY(1,1),
    NombreEspecialidad NVARCHAR(100) NOT NULL UNIQUE,
    Estado BIT DEFAULT 1
);

-- Bloque B: Entidades y Usuarios
-- 5. Clínicas, Farmacias y Laboratorios
CREATE TABLE Entidades (
    EntidadID INT PRIMARY KEY IDENTITY(1,1),
    NombreEntidad NVARCHAR(150) NOT NULL,
    TipoEntidad NVARCHAR(20) CHECK (TipoEntidad IN ('Clinica', 'Farmacia', 'Laboratorio')),
    RTN NVARCHAR(20),
    Direccion NVARCHAR(MAX),
    Telefono NVARCHAR(20),
    Estado BIT DEFAULT 1
);

-- 6. Usuarios Centralizados
CREATE TABLE Usuarios (
    UsuarioID INT PRIMARY KEY IDENTITY(1,1),
    EntidadID INT NULL, -- NULL para Admin Global o Pacientes
    RolID INT NOT NULL,
    Email NVARCHAR(100) UNIQUE NOT NULL,
    PasswordHash NVARCHAR(MAX) NOT NULL,
    Estado BIT DEFAULT 1,
    FOREIGN KEY (RolID) REFERENCES Roles(RolID),
    FOREIGN KEY (EntidadID) REFERENCES Entidades(EntidadID)
);

-- Bloque C: Perfiles (Doctores, Pacientes) y Operación (Citas, Consultas)
-- 7. Doctores (Con validación profesional)
CREATE TABLE Doctores (
    DoctorID INT PRIMARY KEY IDENTITY(1,1),
    UsuarioID INT UNIQUE NOT NULL,
    EspecialidadID INT NOT NULL,
    Nombre NVARCHAR(100) NOT NULL,
    Apellido NVARCHAR(100) NOT NULL,
    NumeroColegiado NVARCHAR(50) UNIQUE NOT NULL,
    RutaDocumentoValidacion NVARCHAR(MAX),
    EsVerificado BIT DEFAULT 0, -- Validación por Admin
    Estado BIT DEFAULT 1,
    FOREIGN KEY (UsuarioID) REFERENCES Usuarios(UsuarioID),
    FOREIGN KEY (EspecialidadID) REFERENCES Especialidades(EspecialidadID)
);

-- 8. Pacientes
CREATE TABLE Pacientes (
    PacienteID INT PRIMARY KEY IDENTITY(1,1),
    UsuarioID INT UNIQUE NOT NULL,
    DNI NVARCHAR(20) UNIQUE NOT NULL,
    Nombre NVARCHAR(100) NOT NULL,
    Apellido NVARCHAR(100) NOT NULL,
    Telefono NVARCHAR(20),
    Estado BIT DEFAULT 1,
    FOREIGN KEY (UsuarioID) REFERENCES Usuarios(UsuarioID)
);

-- 9. Citas (Vínculo de Salud)
CREATE TABLE Citas (
    CitaID INT PRIMARY KEY IDENTITY(1,1),
    PacienteID INT NOT NULL,
    DoctorID INT NOT NULL,
    EntidadID INT NOT NULL, -- La clínica donde ocurre
    FechaHora DATETIME NOT NULL,
    Motivo NVARCHAR(255),
    EstadoCita NVARCHAR(20) DEFAULT 'Pendiente', -- Pendiente, Completada, Cancelada
    Estado BIT DEFAULT 1,
    FOREIGN KEY (PacienteID) REFERENCES Pacientes(PacienteID),
    FOREIGN KEY (DoctorID) REFERENCES Doctores(DoctorID),
    FOREIGN KEY (EntidadID) REFERENCES Entidades(EntidadID)
);

-- 10. Consultas y Expediente
CREATE TABLE Consultas (
    ConsultaID INT PRIMARY KEY IDENTITY(1,1),
    CitaID INT UNIQUE NOT NULL,
    Diagnostico NVARCHAR(MAX) NOT NULL,
    NotasMedicas NVARCHAR(MAX),
    FechaCreacion DATETIME DEFAULT GETDATE(),
    Estado BIT DEFAULT 1,
    FOREIGN KEY (CitaID) REFERENCES Citas(CitaID)
);
-- Bloque D: Recetas, Laboratorios y Pagos (Cabecera y Detalle)
-- 11. Recetas (Para Farmacia)
CREATE TABLE Recetas (
    RecetaID INT PRIMARY KEY IDENTITY(1,1),
    ConsultaID INT NOT NULL,
    CodigoCanje UNIQUEIDENTIFIER DEFAULT NEWID(),
    NombreMedicamento NVARCHAR(200) NOT NULL,
    Dosis NVARCHAR(200) NOT NULL,
    Indicaciones NVARCHAR(MAX) NOT NULL,
    YaCanjeada BIT DEFAULT 0,
    Estado BIT DEFAULT 1,
    FechaEmision datetime null,
    FOREIGN KEY (ConsultaID) REFERENCES Consultas(ConsultaID)
);

-- 12. Resultados de Laboratorio (Para Pacientes)
CREATE TABLE Resultados_Laboratorio (
    ResultadoID INT PRIMARY KEY IDENTITY(1,1),
    PacienteID INT NOT NULL,
    LaboratorioID INT NOT NULL, -- UsuarioID del Laboratorio
    NombreEstudio NVARCHAR(200),
    RutaArchivo NVARCHAR(MAX),
    FechaCarga DATETIME DEFAULT GETDATE(),
    Estado BIT DEFAULT 1,
    FOREIGN KEY (PacienteID) REFERENCES Pacientes(PacienteID),
    FOREIGN KEY (LaboratorioID) REFERENCES Usuarios(UsuarioID)
);

-- 13. Pagos (Pasarela Implementación Futura)
--  Cabecera del Pago (El Ticket Total)
CREATE TABLE Pagos (
    PagoID INT PRIMARY KEY IDENTITY(1,1),
    UsuarioID INT NOT NULL, -- El Paciente que paga
    MontoTotal DECIMAL(18,2) NOT NULL,
    MetodoPago NVARCHAR(50), 
    ReferenciaPasarela NVARCHAR(100), 
    EstadoPago NVARCHAR(20) DEFAULT 'Pendiente', 
    FechaPago DATETIME DEFAULT GETDATE(),
    FOREIGN KEY (UsuarioID) REFERENCES Usuarios(UsuarioID)
);

-- 14. Detalle del Pago (Desglose de lo que se está pagando)
CREATE TABLE Detalle_Pagos (
    DetalleID INT PRIMARY KEY IDENTITY(1,1),
    PagoID INT NOT NULL,
    EntidadID INT NOT NULL, -- A quién se le debe ese dinero (Clínica A, Farmacia B, etc.)
    TipoConcepto NVARCHAR(50) CHECK (TipoConcepto IN ('Consulta', 'Medicamento', 'Estudio')),
    ReferenciaID INT NOT NULL, -- El ID de la Cita, Receta o Estudio
    MontoSubtotal DECIMAL(18,2) NOT NULL,
    FOREIGN KEY (PagoID) REFERENCES Pagos(PagoID),
    FOREIGN KEY (EntidadID) REFERENCES Entidades(EntidadID)
);

GO

-- 3. INSERCIÓN DE DATOS MAESTROS (DML)
-- Insertar Roles iniciales
INSERT INTO Roles (NombreRol) VALUES ('Admin'), ('Doctor'), ('Paciente'), ('Farmacia'), ('Laboratorio');
-- Insertar Especialidades base, se ingresan solo estas especialidades por motivo de pruebas en DB
INSERT INTO Especialidades (NombreEspecialidad) VALUES ('Medicina General'), ('Pediatría'), ('Ginecología');
-- Insertar Permisos de sistema
INSERT INTO Permisos (NombrePermiso, Modulo) VALUES 
('GESTION_USUARIOS', 'Administrador'),
('VER_EXPEDIENTE', 'Médicos'),
('ADJUNTAR_RESULTADOS', 'Laboratorios'),
('CANJEAR_RECETAS', 'Farmacias');
GO

-- 4. CAPA DE INTELIGENCIA (VISTAS)
-- Crear vw_ReporteCitasLogistica
CREATE VIEW vw_ReporteCitasLogistica AS
SELECT 
    C.CitaID,
    C.DoctorID, 
    E.NombreEntidad AS Clinica,
    D.Nombre + ' ' + D.Apellido AS Doctor,
    P.Nombre + ' ' + P.Apellido AS Paciente,
    C.FechaHora,
    C.EstadoCita
FROM Citas C
JOIN Entidades E ON C.EntidadID = E.EntidadID
JOIN Doctores D ON C.DoctorID = D.DoctorID
JOIN Pacientes P ON C.PacienteID = P.PacienteID
WHERE C.Estado = 1;
GO
-- Crear vw_ConsolidadoPagos
CREATE VIEW vw_ConsolidadoPagos AS
SELECT 
    E.NombreEntidad,
    DP.TipoConcepto,
    SUM(DP.MontoSubtotal) AS TotalRecaudado,
    COUNT(DP.DetalleID) AS CantidadTransacciones
FROM Detalle_Pagos DP
JOIN Entidades E ON DP.EntidadID = E.EntidadID
JOIN Pagos P ON DP.PagoID = P.PagoID
WHERE P.EstadoPago = 'Pagado'
GROUP BY E.NombreEntidad, DP.TipoConcepto;
GO
-- Crear vw_MedicosPendientesVerificar
CREATE VIEW vw_MedicosPendientesVerificar AS
SELECT 
    D.DoctorID,
    D.Nombre + ' ' + D.Apellido AS Medico,
    ES.NombreEspecialidad,
    D.NumeroColegiado,
    D.RutaDocumentoValidacion,
    U.Email
FROM Doctores D
JOIN Especialidades ES ON D.EspecialidadID = ES.EspecialidadID
JOIN Usuarios U ON D.UsuarioID = U.UsuarioID
WHERE D.EsVerificado = 0 AND D.Estado = 1;
GO

-- 5. CAPA DE LÓGICA DE NEGOCIO (PROCEDIMIENTOS ALMACENADOS)
-- Crear sp_RegistrarPaciente
CREATE PROCEDURE sp_RegistrarPaciente
    @Email NVARCHAR(100),
    @PasswordHash NVARCHAR(MAX),
    @DNI NVARCHAR(20),
    @Nombre NVARCHAR(100),
    @Apellido NVARCHAR(100),
    @Telefono NVARCHAR(20),
    @RolID INT
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        BEGIN TRANSACTION;
            INSERT INTO Usuarios (RolID, Email, PasswordHash, EntidadID, Estado)
            VALUES (@RolID, @Email, @PasswordHash, NULL, 1);

            DECLARE @UserID INT = SCOPE_IDENTITY();

            INSERT INTO Pacientes (UsuarioID, DNI, Nombre, Apellido, Telefono, Estado)
            VALUES (@UserID, @DNI, @Nombre, @Apellido, @Telefono, 1);
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END;
GO
-- Crear sp_RegistrarDoctor
CREATE PROCEDURE sp_RegistrarDoctor
    @Email NVARCHAR(100),
    @PasswordHash NVARCHAR(MAX),
    @RolID INT,
    @EspecialidadID INT,
    @EntidadID INT, 
    @Nombre NVARCHAR(100),
    @Apellido NVARCHAR(100),
    @NumeroColegiado NVARCHAR(50),
    @RutaDocumento NVARCHAR(MAX)
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        BEGIN TRANSACTION;
            INSERT INTO Usuarios (RolID, Email, PasswordHash, EntidadID, Estado)
            VALUES (@RolID, @Email, @PasswordHash, @EntidadID, 1);

            DECLARE @UserID INT = SCOPE_IDENTITY();

            INSERT INTO Doctores (UsuarioID, EspecialidadID, Nombre, Apellido, NumeroColegiado, RutaDocumentoValidacion, EsVerificado, Estado)
            VALUES (@UserID, @EspecialidadID, @Nombre, @Apellido, @NumeroColegiado, @RutaDocumento, 0, 1);
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END;
GO
-- Crear sp_AgendarCita
CREATE PROCEDURE sp_AgendarCita
    @PacienteID INT,
    @DoctorID INT,
    @EntidadID INT,
    @FechaHora DATETIME,
    @Motivo NVARCHAR(255),
    @EstadoCita NVARCHAR(20) 
AS
BEGIN
    INSERT INTO Citas (PacienteID, DoctorID, EntidadID, FechaHora, Motivo, EstadoCita, Estado)
    VALUES (@PacienteID, @DoctorID, @EntidadID, @FechaHora, @Motivo, @EstadoCita, 1);
END;
GO
-- Crear sp_FinalizarConsulta
CREATE PROCEDURE sp_FinalizarConsulta
    @CitaID INT,
    @Diagnostico NVARCHAR(MAX),
    @NotasMedicas NVARCHAR(MAX),
    @DetalleMedicamentos NVARCHAR(MAX),
    @EstadoFinalCita NVARCHAR(20) 
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        BEGIN TRANSACTION;
            INSERT INTO Consultas (CitaID, Diagnostico, NotasMedicas, FechaCreacion, Estado)
            VALUES (@CitaID, @Diagnostico, @NotasMedicas, GETDATE(), 1);

            DECLARE @ConsultaID INT = SCOPE_IDENTITY();

            INSERT INTO Recetas (ConsultaID, DetalleMedicamentos, YaCanjeada, Estado)
            VALUES (@ConsultaID, @DetalleMedicamentos, 0, 1);

            UPDATE Citas SET EstadoCita = @EstadoFinalCita WHERE CitaID = @CitaID;
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END;
GO
-- Crear sp_ProcesarPago
CREATE PROCEDURE sp_ProcesarPago
    @UsuarioID INT,
    @EntidadID INT, 
    @ReferenciaID INT, 
    @TipoConcepto NVARCHAR(50), 
    @MontoTotal DECIMAL(18,2),
    @MetodoPago NVARCHAR(50),
    @ReferenciaPasarela NVARCHAR(100),
    @EstadoPago NVARCHAR(20)
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        BEGIN TRANSACTION;
            
            INSERT INTO Pagos (UsuarioID, MontoTotal, MetodoPago, ReferenciaPasarela, EstadoPago, FechaPago)
            VALUES (@UsuarioID, @MontoTotal, @MetodoPago, @ReferenciaPasarela, @EstadoPago, GETDATE());

            DECLARE @PagoID INT = SCOPE_IDENTITY();

            
            INSERT INTO Detalle_Pagos (PagoID, EntidadID, TipoConcepto, ReferenciaID, MontoSubtotal)
            VALUES (@PagoID, @EntidadID, @TipoConcepto, @ReferenciaID, @MontoTotal);
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END;
GO

PRINT 'Instalación finalizada con éxito.';