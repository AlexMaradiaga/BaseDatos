USE [DB_MedCore_Global];
GO

-- 1. Eliminar la tabla actual con diseño incorrecto
IF OBJECT_ID('dbo.HistorialPagosSaaS', 'U') IS NOT NULL
    DROP TABLE dbo.HistorialPagosSaaS;
GO

-- 2. Crear la tabla correctamente
CREATE TABLE dbo.HistorialPagosSaaS (
    HistorialID INT IDENTITY(1,1) PRIMARY KEY, 
    PagoID INT NOT NULL,                       
    PlanID INT NOT NULL,
    MontoPagado DECIMAL(18,2) NOT NULL,
    TokenPasarela NVARCHAR(100) NOT NULL,
    FechaPago DATETIME NOT NULL DEFAULT GETDATE(),
    
    -- Relación de clave foránea con la tabla Pagos
    CONSTRAINT FK_HistorialPagosSaaS_Pagos FOREIGN KEY (PagoID) 
        REFERENCES dbo.Pagos(PagoID) ON DELETE CASCADE
);

GO

SELECT 
    cc.name AS NombreRestriccion,
    cc.definition AS ReglaPermitida
FROM sys.check_constraints cc
INNER JOIN sys.tables t ON cc.parent_object_id = t.object_id
WHERE t.name = 'Detalle_Pagos' 
  AND cc.name LIKE '%TipoC%';

GO

-- 1. Eliminar la restricción actual que limita a Estudio, Medicamento y Consulta
ALTER TABLE dbo.Detalle_Pagos 
DROP CONSTRAINT CK__Detalle_P__TipoC__0D7A0286;
GO

-- 2. Crear la nueva restricción incluyendo 'SuscripcionSaaS'
ALTER TABLE dbo.Detalle_Pagos 
ADD CONSTRAINT CK_Detalle_Pagos_TipoConcepto 
CHECK (
    [TipoConcepto] = 'Estudio' OR 
    [TipoConcepto] = 'Medicamento' OR 
    [TipoConcepto] = 'Consulta' OR 
    [TipoConcepto] = 'SuscripcionSaaS'
);
GO