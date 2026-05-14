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
    IF @TieneAccesoGlobal = 0 AND NOT EXISTS (SELECT 1 FROM Citas WHERE PacienteID = @PacienteID AND DoctorID = @DoctorID)
    BEGIN
        RAISERROR('ACCESO RESTRINGIDO: No tiene historial previo con este paciente ni autorización global.', 16, 1);
        RETURN;
    END

    SELECT 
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
        sv.PresionArterial as presion
    FROM Consulta_SignosVitales sv
    INNER JOIN Consultas co ON sv.ConsultaID = co.ConsultaID
    INNER JOIN Citas ci ON co.CitaID = ci.CitaID
    WHERE ci.PacienteID = @PacienteID
    AND (@TieneAccesoGlobal = 1 OR ci.DoctorID = @DoctorID)
    ORDER BY ci.FechaHora DESC;
END;

CREATE OR ALTER PROCEDURE sp_ObtenerCitasDashboardDoctor
    @DoctorID INT,
    @Fecha DATE = NULL
AS
BEGIN
    SET NOCOUNT ON;
    
    IF @Fecha IS NULL SET @Fecha = CAST(GETDATE() AS DATE);

    SELECT 
        c.CitaID as id,
        c.PacienteID as pacienteId,
        (p.Nombre + ' ' + p.Apellido) as nombrePaciente,
        FORMAT(c.FechaHora, 'HH:mm') as hora,
        c.Motivo as motivo,
        c.Estado as estado,
        p.Genero as genero,
        DATEDIFF(YEAR, p.FechaNacimiento, GETDATE()) as edad
    FROM Citas c
    INNER JOIN Pacientes p ON c.PacienteID = p.PacienteID
    WHERE c.DoctorID = @DoctorID
    AND CAST(c.FechaHora AS DATE) = @Fecha
    AND c.Estado <> 'Cancelada'
    ORDER BY c.FechaHora ASC;
END;