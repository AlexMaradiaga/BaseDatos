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
            
            DECLARE @ConsultaID INT;

            -- 1. VERIFICACIÓN Y ACTUALIZACIÓN PROTECTORA DE LA CONSULTA BASE
            IF EXISTS (SELECT 1 FROM Consultas WHERE CitaID = @CitaID)
            BEGIN
                SELECT @ConsultaID = ConsultaID FROM Consultas WHERE CitaID = @CitaID;

                UPDATE Consultas 
                SET Diagnostico = ISNULL(NULLIF(@Diagnostico, ''), 'Sin diagnóstico específico registrado'),
                    NotasMedicas = @NotasMedicas
                WHERE ConsultaID = @ConsultaID;

                -- Limpieza en cascada estricta para evitar duplicaciones
                DELETE FROM Consulta_SignosVitales WHERE ConsultaID = @ConsultaID;
                DELETE FROM Recetas WHERE ConsultaID = @ConsultaID;
                DELETE FROM Consulta_Hallazgos WHERE ConsultaID = @ConsultaID;
                DELETE FROM Consulta_Examen_Sistemas WHERE ConsultaID = @ConsultaID;
            END
            ELSE
            BEGIN
                INSERT INTO Consultas (CitaID, Diagnostico, NotasMedicas, FechaCreacion, Estado)
                VALUES (
                    @CitaID, 
                    ISNULL(NULLIF(@Diagnostico, ''), 'Sin diagnóstico específico registrado'), 
                    @NotasMedicas, 
                    GETDATE(), 
                    1
                );

                SET @ConsultaID = SCOPE_IDENTITY();
            END

            -- 2. INSERTAR SIGNOS VITALES ACTUALIZADOS
            INSERT INTO Consulta_SignosVitales (ConsultaID, PresionArterial, FrecuenciaCardiaca, Temperatura, FrecuenciaRespiratoria, FechaRegistro)
            SELECT 
                @ConsultaID,
                JSON_VALUE(@PayloadJson, '$.signos_vitales.presion'),
                ISNULL(TRY_CAST(JSON_VALUE(@PayloadJson, '$.signos_vitales.pulso') AS INT), 0),
                ISNULL(TRY_CAST(JSON_VALUE(@PayloadJson, '$.signos_vitales.temp') AS FLOAT), 0.0),
                ISNULL(TRY_CAST(JSON_VALUE(@PayloadJson, '$.signos_vitales.respiracion') AS INT), 0),
                GETDATE();
              
            -- 3. INSERTAR RECETAS NUEVAS
            INSERT INTO Recetas (ConsultaID, NombreMedicamento, Dosis, Indicaciones, YaCanjeada, Estado)
            SELECT 
                @ConsultaID, 
                m.NombreMedicamento, 
                m.Dosis, 
                m.Indicaciones, 
                0, 
                1
            FROM OPENJSON(@PayloadJson, '$.detalle_medicamentos')
            WITH (
                NombreMedicamento NVARCHAR(200) '$.NombreMedicamento',
                Dosis NVARCHAR(200) '$.Dosis',
                Indicaciones NVARCHAR(MAX) '$.Indicaciones'
            ) AS m;

            -- 4. PROCESAR EXAMEN FÍSICO POR SISTEMAS (Mapeo Blindado con CROSS APPLY)
            DECLARE @HallazgosRaw NVARCHAR(MAX);

            -- --- Sistema General ---
            DECLARE @ExamenGeneralID INT;
            SET @HallazgosRaw = ISNULL(JSON_QUERY(@PayloadJson, '$.examen_physic_opciones.general'), JSON_QUERY(@PayloadJson, '$.examen_fisico_opciones.general'));
            
            INSERT INTO Consulta_Examen_Sistemas (ConsultaID, SistemaID, EsNormal, NotasAdicionales, CreadoEn)
            VALUES (@ConsultaID, 'general', CASE WHEN EXISTS (SELECT 1 FROM OPENJSON(@HallazgosRaw) WHERE value = 'true' OR value = 1) THEN 0 ELSE 1 END, JSON_VALUE(@PayloadJson, '$.examen_fisico_notas.general'), GETDATE());
            
            SET @ExamenGeneralID = SCOPE_IDENTITY();
            
            IF @ExamenGeneralID IS NOT NULL AND @ConsultaID IS NOT NULL
            BEGIN
                INSERT INTO Consulta_Hallazgos (ConsultaID, ExamenSistemaID, NombreHallazgo, Activo)
                SELECT @ConsultaID, @ExamenGeneralID, j.[key], 1
                FROM OPENJSON(@HallazgosRaw) j
                WHERE j.value = 'true' OR j.value = 1;
            END

            -- --- Sistema Cardiovascular ---
            DECLARE @ExamenCardioID INT;
            SET @HallazgosRaw = JSON_QUERY(@PayloadJson, '$.examen_fisico_opciones.cardiovascular');
            
            INSERT INTO Consulta_Examen_Sistemas (ConsultaID, SistemaID, EsNormal, NotasAdicionales, CreadoEn)
            VALUES (@ConsultaID, 'cardiovascular', CASE WHEN EXISTS (SELECT 1 FROM OPENJSON(@HallazgosRaw) WHERE value = 'true' OR value = 1) THEN 0 ELSE 1 END, JSON_VALUE(@PayloadJson, '$.examen_fisico_notas.cardiovascular'), GETDATE());
            
            SET @ExamenCardioID = SCOPE_IDENTITY();
            
            IF @ExamenCardioID IS NOT NULL AND @ConsultaID IS NOT NULL
            BEGIN
                INSERT INTO Consulta_Hallazgos (ConsultaID, ExamenSistemaID, NombreHallazgo, Activo)
                SELECT @ConsultaID, @ExamenCardioID, j.[key], 1
                FROM OPENJSON(@HallazgosRaw) j
                WHERE j.value = 'true' OR j.value = 1;
            END

            -- --- Sistema Respiratorio ---
            DECLARE @ExamenRespID INT;
            SET @HallazgosRaw = JSON_QUERY(@PayloadJson, '$.examen_fisico_opciones.respiratorio');
            
            INSERT INTO Consulta_Examen_Sistemas (ConsultaID, SistemaID, EsNormal, NotasAdicionales, CreadoEn)
            VALUES (@ConsultaID, 'respiratorio', CASE WHEN EXISTS (SELECT 1 FROM OPENJSON(@HallazgosRaw) WHERE value = 'true' OR value = 1) THEN 0 ELSE 1 END, JSON_VALUE(@PayloadJson, '$.examen_fisico_notas.respiratorio'), GETDATE());
            
            SET @ExamenRespID = SCOPE_IDENTITY();
            
            IF @ExamenRespID IS NOT NULL AND @ConsultaID IS NOT NULL
            BEGIN
                INSERT INTO Consulta_Hallazgos (ConsultaID, ExamenSistemaID, NombreHallazgo, Activo)
                SELECT @ConsultaID, @ExamenRespID, j.[key], 1
                FROM OPENJSON(@HallazgosRaw) j
                WHERE j.value = 'true' OR j.value = 1;
            END

            -- --- Sistema Abdomen ---
            DECLARE @ExamenAbdomenID INT;
            SET @HallazgosRaw = JSON_QUERY(@PayloadJson, '$.examen_fisico_opciones.abdomen');
            
            INSERT INTO Consulta_Examen_Sistemas (ConsultaID, SistemaID, EsNormal, NotasAdicionales, CreadoEn)
            VALUES (@ConsultaID, 'abdomen', CASE WHEN EXISTS (SELECT 1 FROM OPENJSON(@HallazgosRaw) WHERE value = 'true' OR value = 1) THEN 0 ELSE 1 END, JSON_VALUE(@PayloadJson, '$.examen_fisico_notas.abdomen'), GETDATE());
            
            SET @ExamenAbdomenID = SCOPE_IDENTITY();
            
            IF @ExamenAbdomenID IS NOT NULL AND @ConsultaID IS NOT NULL
            BEGIN
                INSERT INTO Consulta_Hallazgos (ConsultaID, ExamenSistemaID, NombreHallazgo, Activo)
                SELECT @ConsultaID, @ExamenAbdomenID, j.[key], 1
                FROM OPENJSON(@HallazgosRaw) j
                WHERE j.value = 'true' OR j.value = 1;
            END

            -- --- Sistema Neurológico ---
            DECLARE @ExamenNeuroID INT;
            SET @HallazgosRaw = JSON_QUERY(@PayloadJson, '$.examen_fisico_opciones.neurologico');
            
            INSERT INTO Consulta_Examen_Sistemas (ConsultaID, SistemaID, EsNormal, NotasAdicionales, CreadoEn)
            VALUES (@ConsultaID, 'neurologico', CASE WHEN EXISTS (SELECT 1 FROM OPENJSON(@HallazgosRaw) WHERE value = 'true' OR value = 1) THEN 0 ELSE 1 END, JSON_VALUE(@PayloadJson, '$.examen_fisico_notas.neurologico'), GETDATE());
            
            SET @ExamenNeuroID = SCOPE_IDENTITY();
            
            IF @ExamenNeuroID IS NOT NULL AND @ConsultaID IS NOT NULL
            BEGIN
                INSERT INTO Consulta_Hallazgos (ConsultaID, ExamenSistemaID, NombreHallazgo, Activo)
                SELECT @ConsultaID, @ExamenNeuroID, j.[key], 1
                FROM OPENJSON(@HallazgosRaw) j
                WHERE j.value = 'true' OR j.value = 1;
            END

            -- 5. ACTUALIZACIÓN DEL ESTADO DE LA CITA
            UPDATE Citas 
            SET EstadoCita = @EstadoFinalCita,
                Motivo = ISNULL(NULLIF(@NotasMedicas, ''), Motivo)
            WHERE CitaID = @CitaID;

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




