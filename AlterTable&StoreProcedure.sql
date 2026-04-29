USE [DB_MedCore_Global]
GO

SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

-- =============================================
-- 1. ACTUALIZACIÓN DE ESTRUCTURA (TABLAS)
-- =============================================

-- Ajustes en la tabla Pacientes
IF NOT EXISTS (SELECT * FROM sys.columns WHERE object_id = OBJECT_ID('Pacientes') AND name = 'Aseguradora')
    ALTER TABLE Pacientes ADD Aseguradora VARCHAR(100) NULL;

IF NOT EXISTS (SELECT * FROM sys.columns WHERE object_id = OBJECT_ID('Pacientes') AND name = 'NumeroPoliza')
    ALTER TABLE Pacientes ADD NumeroPoliza VARCHAR(50) NULL;

IF NOT EXISTS (SELECT * FROM sys.columns WHERE object_id = OBJECT_ID('Pacientes') AND name = 'NombreContactoEmergencia')
    ALTER TABLE Pacientes ADD NombreContactoEmergencia VARCHAR(100) NULL; -- Corregido el nombre para match con el SP

IF NOT EXISTS (SELECT * FROM sys.columns WHERE object_id = OBJECT_ID('Pacientes') AND name = 'TelefonoContactoEmergencia')
    ALTER TABLE Pacientes ADD TelefonoContactoEmergencia VARCHAR(20) NULL;

IF NOT EXISTS (SELECT * FROM sys.columns WHERE object_id = OBJECT_ID('Pacientes') AND name = 'Edad')
    ALTER TABLE Pacientes ADD Edad INT NULL;

IF NOT EXISTS (SELECT * FROM sys.columns WHERE object_id = OBJECT_ID('Pacientes') AND name = 'Genero')
    ALTER TABLE Pacientes ADD Genero CHAR(1) NULL;
GO

-- Ajustes en la tabla Citas
IF NOT EXISTS (SELECT * FROM sys.columns WHERE object_id = OBJECT_ID('Citas') AND name = 'Sintomas')
    ALTER TABLE Citas ADD Sintomas NVARCHAR(MAX) NULL;

IF NOT EXISTS (SELECT * FROM sys.columns WHERE object_id = OBJECT_ID('Citas') AND name = 'Alergias')
    ALTER TABLE Citas ADD Alergias NVARCHAR(MAX) NULL;

IF NOT EXISTS (SELECT * FROM sys.columns WHERE object_id = OBJECT_ID('Citas') AND name = 'MedicamentosActuales')
    ALTER TABLE Citas ADD MedicamentosActuales NVARCHAR(MAX) NULL;
GO

-- =============================================
-- 2. PROCEDIMIENTO ALMACENADO
-- =============================================

ALTER PROCEDURE [dbo].[sp_AgendarCita]
    @UsuarioID INT,
    @DoctorID INT,
    @EntidadID INT,
    @FechaHora DATETIME,
    @Motivo NVARCHAR(255),
    @EstadoCita NVARCHAR(20),
    @Sintomas NVARCHAR(MAX),
    @Alergias NVARCHAR(MAX),
    @Edad INT = NULL,
    @Genero CHAR(1) = NULL,
    @Aseguradora NVARCHAR(100) = NULL,
    @NumeroPoliza NVARCHAR(50) = NULL,
    @NombreContactoEmergencia NVARCHAR(100) = NULL,
    @TelefonoContactoEmergencia NVARCHAR(20) = NULL,
    @MedicamentosActuales NVARCHAR(MAX) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @ActualPacienteID INT;

    SELECT @ActualPacienteID = PacienteID FROM Pacientes WHERE UsuarioID = @UsuarioID;

    IF @ActualPacienteID IS NULL
    BEGIN
        RAISERROR('Error: El perfil de paciente no existe para este usuario.', 16, 1);
        RETURN;
    END

    BEGIN TRY
        BEGIN TRANSACTION;

            UPDATE Pacientes 
            SET Edad = COALESCE(@Edad, Edad),
                Genero = COALESCE(@Genero, Genero),
                Aseguradora = COALESCE(@Aseguradora, Aseguradora),
                NumeroPoliza = COALESCE(@NumeroPoliza, NumeroPoliza),
                NombreContactoEmergencia = COALESCE(@NombreContactoEmergencia, NombreContactoEmergencia),
                TelefonoContactoEmergencia = COALESCE(@TelefonoContactoEmergencia, TelefonoContactoEmergencia)
            WHERE PacienteID = @ActualPacienteID;

            INSERT INTO Citas (
                PacienteID, 
                DoctorID, 
                EntidadID, 
                FechaHora, 
                Motivo, 
                EstadoCita, 
                Sintomas, 
                Alergias, 
                MedicamentosActuales, 
                Estado
            )
            VALUES (
                @ActualPacienteID, 
                @DoctorID, 
                @EntidadID, 
                @FechaHora, 
                @Motivo, 
                @EstadoCita, 
                @Sintomas, 
                @Alergias, 
                @MedicamentosActuales, 
                1
            );

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END;
GO