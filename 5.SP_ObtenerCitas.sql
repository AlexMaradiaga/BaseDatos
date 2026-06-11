USE DB_MedCore_Global;
GO
IF OBJECT_ID('sp_ObtenerCitasDashboardDoctor', 'P') IS NOT NULL
    DROP PROCEDURE sp_ObtenerCitasDashboardDoctor;
GO

CREATE PROCEDURE sp_ObtenerCitasDashboardDoctor
    @UsuarioID INT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT 
        C.CitaID,
        C.FechaHora,
        C.Motivo,
        C.Sintomas,
        P.Nombre + ' ' + P.Apellido as Paciente,
        P.Edad,
        P.Genero,
        ISNULL(C.EstadoCita, 'Pendiente') as EstadoCita 
    FROM Citas C
    INNER JOIN Pacientes P ON C.PacienteID = P.PacienteID
    INNER JOIN Doctores D ON C.DoctorID = D.DoctorID
    WHERE D.UsuarioID = @UsuarioID
      AND C.Estado = 1
      AND CAST(C.FechaHora AS DATE) = CAST(GETDATE() AS DATE) 
    ORDER BY C.FechaHora ASC;
END;
GO