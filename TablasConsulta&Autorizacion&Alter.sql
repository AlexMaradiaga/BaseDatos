CREATE TABLE Consulta_SignosVitales (
    SignoVitalID INT PRIMARY KEY IDENTITY(1,1),
    ConsultaID INT NOT NULL,
    PresionArterial VARCHAR(20),
    FrecuenciaCardiaca INT,   
    FrecuenciaRespiratoria INT,  
    Temperatura DECIMAL(4,2),    
    SaturacionOxigeno INT,       
    FechaRegistro DATETIME DEFAULT GETDATE(),
    FOREIGN KEY (ConsultaID) REFERENCES Consultas(ConsultaID)

);


CREATE TABLE Consulta_Examen_Sistemas (
    ExamenSistemaID INT PRIMARY KEY IDENTITY(1,1),
    ConsultaID INT NOT NULL,
    SistemaID VARCHAR(50) NOT NULL, 
    EsNormal BIT NOT NULL DEFAULT 0,
    NotasAdicionales NVARCHAR(MAX),
    CreadoEn DATETIME DEFAULT GETDATE(),
    ActualizadoEn DATETIME, 
    FOREIGN KEY (ConsultaID) REFERENCES Consultas(ConsultaID)
);

CREATE TABLE Consulta_Hallazgos (
    HallazgoID INT PRIMARY KEY IDENTITY(1,1),
    ExamenSistemaID INT NOT NULL,
    NombreHallazgo VARCHAR(100) NOT NULL,
    Activo BIT DEFAULT 1,
    FOREIGN KEY (ExamenSistemaID) REFERENCES Consulta_Examen_Sistemas(ExamenSistemaID)
);


CREATE TABLE Paciente_Autorizacion_Medico (
    AutorizacionID INT PRIMARY KEY IDENTITY(1,1),
    PacienteID INT NOT NULL,
    DoctorID INT NOT NULL,
    FechaAutorizacion DATETIME DEFAULT GETDATE(),
    FechaExpiracion DATETIME, 
    Estado BIT DEFAULT 1, 
    FOREIGN KEY (PacienteID) REFERENCES Pacientes(PacienteID),
    FOREIGN KEY (DoctorID) REFERENCES Doctores(DoctorID)

);

ALTER TABLE Resultados_Laboratorio
ADD DoctorID INT NULL;

ALTER TABLE Resultados_Laboratorio
ADD CONSTRAINT FK_Resultados_Doctor 
FOREIGN KEY (DoctorID) REFERENCES Doctores(DoctorID);
