USE DB_MedCore_Global;
GO

IF OBJECT_ID('dbo.sp_FinalizarConsulta', 'P') IS NOT NULL
    DROP PROCEDURE dbo.sp_FinalizarConsulta;
GO

CREATE PROCEDURE sp_FinalizarConsulta
    @CitaID INT,
    @Diagnostico NVARCHAR(MAX),
    @NotasMedicas NVARCHAR(MAX),
    @PayloadJson NVARCHAR(MAX), 
    @EstadoFinalCita NVARCHAR(20) 
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        BEGIN TRANSACTION;
            
            INSERT INTO Consultas (CitaID, Diagnostico, NotasMedicas, FechaCreacion, Estado)
            VALUES (@CitaID, @Diagnostico, @NotasMedicas, GETDATE(), 1);

            DECLARE @ConsultaID INT = SCOPE_IDENTITY();

            INSERT INTO Consulta_SignosVitales (ConsultaID, PresionArterial, FrecuenciaCardiaca, Temperatura, FrecuenciaRespiratoria, FechaRegistro)
            SELECT 
                @ConsultaID,
                JSON_VALUE(@PayloadJson, '$.signos_vitales.presion'),
                ISNULL(TRY_CAST(JSON_VALUE(@PayloadJson, '$.signos_vitales.pulso') AS INT), 0),
                ISNULL(TRY_CAST(JSON_VALUE(@PayloadJson, '$.signos_vitales.temp') AS FLOAT), 0.0),
                ISNULL(TRY_CAST(JSON_VALUE(@PayloadJson, '$.signos_vitales.respiracion') AS INT), 0),
                GETDATE();

            INSERT INTO Recetas (ConsultaID, NombreMedicamento, Dosis, Indicaciones, YaCanjeada, Estado)
            SELECT @ConsultaID, NombreMedicamento, Dosis, Indicaciones, 0, 1
            FROM OPENJSON(@PayloadJson, '$.detalle_medicamentos')
            WITH (
                NombreMedicamento NVARCHAR(200) '$.NombreMedicamento',
                Dosis NVARCHAR(200) '$.Dosis',
                Indicaciones NVARCHAR(MAX) '$.Indicaciones'
            );

            DECLARE @ExamenID INT;
            DECLARE @HallazgosRaw NVARCHAR(MAX);

            SET @HallazgosRaw = JSON_QUERY(@PayloadJson, '$.examen_fisico_opciones.general');
            INSERT INTO Consulta_Examen_Sistemas (ConsultaID, SistemaID, EsNormal, NotasAdicionales, CreadoEn)
            VALUES (@ConsultaID, 'general', CASE WHEN EXISTS (SELECT 1 FROM OPENJSON(@HallazgosRaw) WHERE value = 'true' OR value = 1) THEN 0 ELSE 1 END, JSON_VALUE(@PayloadJson, '$.examen_fisico_notas.general'), GETDATE());
            SET @ExamenID = SCOPE_IDENTITY();
            INSERT INTO Consulta_Hallazgos (ExamenSistemaID, NombreHallazgo) SELECT @ExamenID, [key] FROM OPENJSON(@HallazgosRaw) WHERE value = 'true' OR value = 1;

            SET @HallazgosRaw = JSON_QUERY(@PayloadJson, '$.examen_fisico_opciones.cardiovascular');
            INSERT INTO Consulta_Examen_Sistemas (ConsultaID, SistemaID, EsNormal, NotasAdicionales, CreadoEn)
            VALUES (@ConsultaID, 'cardiovascular', CASE WHEN EXISTS (SELECT 1 FROM OPENJSON(@HallazgosRaw) WHERE value = 'true' OR value = 1) THEN 0 ELSE 1 END, JSON_VALUE(@PayloadJson, '$.examen_fisico_notas.cardiovascular'), GETDATE());
            SET @ExamenID = SCOPE_IDENTITY();
            INSERT INTO Consulta_Hallazgos (ExamenSistemaID, NombreHallazgo) SELECT @ExamenID, [key] FROM OPENJSON(@HallazgosRaw) WHERE value = 'true' OR value = 1;

            SET @HallazgosRaw = JSON_QUERY(@PayloadJson, '$.examen_fisico_opciones.respiratorio');
            INSERT INTO Consulta_Examen_Sistemas (ConsultaID, SistemaID, EsNormal, NotasAdicionales, CreadoEn)
            VALUES (@ConsultaID, 'respiratorio', CASE WHEN EXISTS (SELECT 1 FROM OPENJSON(@HallazgosRaw) WHERE value = 'true' OR value = 1) THEN 0 ELSE 1 END, JSON_VALUE(@PayloadJson, '$.examen_fisico_notas.respiratorio'), GETDATE());
            SET @ExamenID = SCOPE_IDENTITY();
            INSERT INTO Consulta_Hallazgos (ExamenSistemaID, NombreHallazgo) SELECT @ExamenID, [key] FROM OPENJSON(@HallazgosRaw) WHERE value = 'true' OR value = 1;

            SET @HallazgosRaw = JSON_QUERY(@PayloadJson, '$.examen_fisico_opciones.abdomen');
            INSERT INTO Consulta_Examen_Sistemas (ConsultaID, SistemaID, EsNormal, NotasAdicionales, CreadoEn)
            VALUES (@ConsultaID, 'abdomen', CASE WHEN EXISTS (SELECT 1 FROM OPENJSON(@HallazgosRaw) WHERE value = 'true' OR value = 1) THEN 0 ELSE 1 END, JSON_VALUE(@PayloadJson, '$.examen_fisico_notas.abdomen'), GETDATE());
            SET @ExamenID = SCOPE_IDENTITY();
            INSERT INTO Consulta_Hallazgos (ExamenSistemaID, NombreHallazgo) SELECT @ExamenID, [key] FROM OPENJSON(@HallazgosRaw) WHERE value = 'true' OR value = 1;

            SET @HallazgosRaw = JSON_QUERY(@PayloadJson, '$.examen_fisico_opciones.neurologico');
            INSERT INTO Consulta_Examen_Sistemas (ConsultaID, SistemaID, EsNormal, NotasAdicionales, CreadoEn)
            VALUES (@ConsultaID, 'neurologico', CASE WHEN EXISTS (SELECT 1 FROM OPENJSON(@HallazgosRaw) WHERE value = 'true' OR value = 1) THEN 0 ELSE 1 END, JSON_VALUE(@PayloadJson, '$.examen_fisico_notas.neurologico'), GETDATE());
            SET @ExamenID = SCOPE_IDENTITY();
            INSERT INTO Consulta_Hallazgos (ExamenSistemaID, NombreHallazgo) SELECT @ExamenID, [key] FROM OPENJSON(@HallazgosRaw) WHERE value = 'true' OR value = 1;

            UPDATE Citas SET EstadoCita = @EstadoFinalCita WHERE CitaID = @CitaID;

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END;
GO
DROP TABLE dbo.Consulta_Hallazgos;

GO

CREATE TABLE Consulta_Hallazgos (
    HallazgoID INT PRIMARY KEY IDENTITY(1,1),
    ConsultaID INT NOT NULL,
    ExamenSistemaID INT NOT NULL,
    NombreHallazgo VARCHAR(100) NOT NULL,
    Activo BIT DEFAULT 1,
    FOREIGN KEY (ConsultaID) REFERENCES Consultas(ConsultaID),
    FOREIGN KEY (ExamenSistemaID) REFERENCES Consulta_Examen_Sistemas(ExamenSistemaID)
);
GO

CREATE NONCLUSTERED INDEX IX_Consulta_Hallazgos_ConsultaID 
ON Consulta_Hallazgos(ConsultaID)

GO
CREATE OR ALTER PROCEDURE sp_ObtenerDetalleConsultaModal
    @ConsultaID INT,
    @DoctorID INT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT 
        co.ConsultaID,
        co.CitaID,
        co.Diagnostico,
        co.NotasMedicas AS NotasEvolucionSubjetiva,
        co.Estado
    FROM Consultas co
    WHERE co.ConsultaID = @ConsultaID;

    SELECT 
        ces.ExamenSistemaID,
        ces.SistemaID AS Sistema, 
        CASE WHEN ces.EsNormal = 1 THEN 'Normal' ELSE 'Anormal' END AS Condicion,
        ces.NotasAdicionales AS Detalle
    FROM Consulta_Examen_Sistemas ces
    WHERE ces.ConsultaID = @ConsultaID;

    SELECT 
        ch.ExamenSistemaID,              
        ces.SistemaID AS Sistema,        
        ch.NombreHallazgo AS Hallazgo,
        CASE WHEN ch.Activo = 1 THEN 'Activo' ELSE 'Inactivo' END AS EstadoHallazgo
    FROM Consulta_Hallazgos ch
    INNER JOIN Consulta_Examen_Sistemas ces ON ch.ExamenSistemaID = ces.ExamenSistemaID
    WHERE ch.ConsultaID = @ConsultaID;
END;
GO

IF NOT EXISTS (SELECT * FROM sys.indexes WHERE name = 'IX_Consulta_Examen_Sistemas_ConsultaID')
    CREATE NONCLUSTERED INDEX IX_Consulta_Examen_Sistemas_ConsultaID 
    ON Consulta_Examen_Sistemas(ConsultaID);
GO

IF NOT EXISTS (SELECT * FROM sys.indexes WHERE name = 'IX_Consulta_Hallazgos_ExamenSistemaID')
    CREATE NONCLUSTERED INDEX IX_Consulta_Hallazgos_ExamenSistemaID 
    ON Consulta_Hallazgos(ExamenSistemaID);
GO

DROP TABLE IF EXISTS Recetas;
GO

CREATE TABLE Recetas(
    RecetaID int IDENTITY(1,1) NOT NULL,
    ConsultaID int NOT NULL,
    CodigoCanje uniqueidentifier NULL DEFAULT (newid()), 
    NombreMedicamento nvarchar(200) NOT NULL,            
    Dosis nvarchar(200) NOT NULL,                        
    Indicaciones nvarchar(max) NOT NULL,                  
    YaCanjeada bit NULL DEFAULT ((0)),
    Estado bit NULL DEFAULT ((1)),
    FechaEmision DATETIME DEFAULT GETDATE(),
PRIMARY KEY CLUSTERED (RecetaID ASC)
) ON [PRIMARY];
GO

ALTER TABLE Recetas WITH CHECK ADD FOREIGN KEY(ConsultaID)
REFERENCES Consultas (ConsultaID);
GO

USE DB_MedCore_Global;
GO


