USE DB_MedCore_Global;
GO
IF NOT EXISTS (SELECT * FROM sys.columns WHERE object_id = OBJECT_ID('Pacientes') AND name = 'TipoSangre')
    ALTER TABLE Pacientes ADD TipoSangre VARCHAR(10) NULL;
GO

CREATE OR ALTER PROCEDURE sp_ObtenerHistorialClinico
    @PacienteID INT,
    @DoctorID INT
AS
BEGIN
    SET NOCOUNT ON;
    
    DECLARE @TieneAccesoGlobal BIT = 0;
    
    IF EXISTS (
        SELECT 1 FROM Paciente_Autorizacion_Medico 
        WHERE PacienteID = @PacienteID AND DoctorID = @DoctorID AND Estado = 1 
        AND (FechaExpiracion IS NULL OR FechaExpiracion > GETDATE())
    )
    BEGIN
        SET @TieneAccesoGlobal = 1;
    END

    SELECT 
        co.ConsultaID AS id,
        ci.FechaHora as fecha,
        (d.Nombre + ' ' + d.Apellido) as medico,
        esp.NombreEspecialidad as especialidad,
        co.Diagnostico as diagnostico,
        co.NotasMedicas as tratamiento
    FROM Consultas co
    INNER JOIN Citas ci ON co.CitaID = ci.CitaID
    INNER JOIN Doctores d ON ci.DoctorID = d.DoctorID
    INNER JOIN Especialidades esp ON d.EspecialidadID = esp.EspecialidadID
    WHERE ci.PacienteID = @PacienteID
      AND (@TieneAccesoGlobal = 1 OR ci.DoctorID = @DoctorID)
    ORDER BY ci.FechaHora DESC;

    SELECT 
        NombreEstudio as estudio, 
        FechaCarga as fecha,
        RutaArchivo as url_pdf 
    FROM Resultados_Laboratorio
    WHERE PacienteID = @PacienteID
      AND (@TieneAccesoGlobal = 1 OR DoctorID = @DoctorID)
    ORDER BY FechaCarga DESC;

    SELECT TOP 6 
        ci.FechaHora as periodo, 
        sv.PresionArterial as presion,
        sv.FrecuenciaCardiaca as pulso,
        sv.Temperatura as temperatura,
        sv.SaturacionOxigeno as saturacion,
        sv.FrecuenciaRespiratoria as respiracion
    FROM Consulta_SignosVitales sv
    INNER JOIN Consultas co ON sv.ConsultaID = co.ConsultaID
    INNER JOIN Citas ci ON co.CitaID = ci.CitaID
    WHERE ci.PacienteID = @PacienteID
      AND (@TieneAccesoGlobal = 1 OR ci.DoctorID = @DoctorID)
    ORDER BY ci.FechaHora DESC;

    SELECT TOP 1
        (P.Nombre + ' ' + P.Apellido) as nombre,
        P.Edad,
        P.Genero,
        ISNULL(P.TipoSangre, 'No Registrado') as sangre, 
        ISNULL(C.Alergias, 'Ninguna Reportada') as alergias,
        ISNULL(C.MedicamentosActuales, 'Ninguno') as cronico,
        ISNULL(P.Aseguradora, 'Particular') as seguro,
        P.NumeroPoliza as poliza
    FROM Pacientes P
    LEFT JOIN Citas C ON P.PacienteID = C.PacienteID
    WHERE P.PacienteID = @PacienteID
    ORDER BY C.FechaHora DESC;

    SELECT @TieneAccesoGlobal AS AutorizacionGlobal;
END;
GO