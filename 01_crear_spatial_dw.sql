CREATE EXTENSION postgis;
CREATE EXTENSION postgis_raster;


-- =====================
-- DIMENSIONES GEOGRÁFICAS
-- =====================
-- =====================
-- SCHEMA
-- =====================
CREATE SCHEMA IF NOT EXISTS dw;

-- =====================
-- DDL - TABLAS
-- =====================

CREATE TABLE dw.pais (
    pais_id     SERIAL PRIMARY KEY,
    id_0        FLOAT8,
    iso    VARCHAR(3),
    name   VARCHAR(75),
    geom   GEOMETRY(MultiPolygon, 5243)
);

CREATE TABLE dw.estado (
    estado_id       SERIAL PRIMARY KEY,
    id_1            FLOAT8,
    name     VARCHAR(75),
    varname  VARCHAR(150),
    geom     GEOMETRY(MultiPolygon, 5243),
    pais_id         INTEGER NOT NULL REFERENCES dw.pais(pais_id)
);

CREATE TABLE dw.region (
    reg_id      SERIAL PRIMARY KEY,
    id_2        FLOAT8,
    name    VARCHAR(75),
    varname VARCHAR(150),
    tipo    VARCHAR(50),
    geom    GEOMETRY(MultiPolygon, 5243),
    estado_id   INTEGER NOT NULL REFERENCES dw.estado(estado_id)
);

CREATE TABLE dw.distrito (
    dist_id      SERIAL PRIMARY KEY,
    id_3         FLOAT8,
    name    VARCHAR(75),
    varname VARCHAR(150),
    tipo    VARCHAR(50),
    geom    GEOMETRY(Point, 5243),
    reg_id       INTEGER REFERENCES dw.region(reg_id),
    estado_id    INTEGER REFERENCES dw.estado(estado_id),
    CONSTRAINT chk_distrito_parent
        CHECK (reg_id IS NOT NULL OR estado_id IS NOT NULL)
);

CREATE TABLE dw.poblacion_estado (
    pob_id   SERIAL PRIMARY KEY,
    estado_id     INTEGER NOT NULL REFERENCES dw.estado(estado_id),
    poblacion   INTEGER
);

CREATE TABLE dw.road (
    road_id     SERIAL PRIMARY KEY,
    med_descri  VARCHAR(100),
    rtt_descri  VARCHAR(100),
    f_code_desc VARCHAR(100),
    geom   GEOMETRY(MultiLineString, 5243),
    pais_id     INTEGER NOT NULL REFERENCES dw.pais(pais_id)
);

CREATE TABLE dw.rail (
    rail_id     SERIAL PRIMARY KEY,
    fid_rail_d  FLOAT8,
    exs_descri  VARCHAR(100),
    fco_descri  VARCHAR(100),
    geom   GEOMETRY(MultiLineString, 5243),
    pais_id     INTEGER NOT NULL REFERENCES dw.pais(pais_id)
);

CREATE TABLE dw.warea (
    warea_id    SERIAL PRIMARY KEY,
    name  VARCHAR(75),
    f_code_desc VARCHAR(100),
    hyc_descri  VARCHAR(100),
    geom  GEOMETRY(MultiPolygon, 5243),
    pais_id     INTEGER NOT NULL REFERENCES dw.pais(pais_id)
);

CREATE TABLE dw.river (
    river_id    SERIAL PRIMARY KEY,
    name  VARCHAR(75),
    f_code_desc VARCHAR(100),
    hyc_descri  VARCHAR(100),
    geom  GEOMETRY(MultiLineString, 5243),
    pais_id     INTEGER NOT NULL REFERENCES dw.pais(pais_id)
);

CREATE TABLE dw.elevation (
    pais_id    INTEGER NOT NULL REFERENCES dw.pais(pais_id),
    rid FLOAT8,
	rast RASTER 
);

-- =====================
-- ÍNDICES ESPACIALES
-- =====================
CREATE INDEX idx_pais_geom     ON dw.pais     USING GIST (geom);
CREATE INDEX idx_estado_geom   ON dw.estado   USING GIST (geom);
CREATE INDEX idx_region_geom   ON dw.region   USING GIST (geom);
CREATE INDEX idx_distrito_geom ON dw.distrito USING GIST (geom);
CREATE INDEX idx_road_geom     ON dw.road     USING GIST (geom);
CREATE INDEX idx_rail_geom     ON dw.rail    USING GIST (geom);
CREATE INDEX idx_warea_geom    ON dw.warea    USING GIST (geom);
CREATE INDEX idx_river_geom    ON dw.river    USING GIST (geom);

-- =====================
-- DML - CARGA DE DATOS
-- =====================

-- 1. pais
INSERT INTO dw.pais (id_0, iso, name, geom)
SELECT id_0, iso, name_0, geom
FROM public.DEU_adm0;

-- 2. estado
INSERT INTO dw.estado (id_1, name, varname, geom, pais_id)
SELECT a1.id_1, a1.name_1, a1.varname_1, a1.geom, p.pais_id
FROM public.DEU_adm1 a1
JOIN dw.pais p ON p.id_0 = a1.id_0;

-- 3. region (solo Regierungsbezirk)
INSERT INTO dw.region (id_2, name, varname, tipo, geom, estado_id)
SELECT a2.id_2, a2.name_2, a2.varname_2, a2.engtype_2, a2.geom, e.estado_id
FROM public.DEU_adm2 a2
JOIN dw.estado e ON e.id_1 = a2.id_1
WHERE a2.type_2 = 'Regierungsbezirk';

-- 4a. distrito - caso normal (via region)
INSERT INTO dw.distrito (id_3, name, varname, tipo, geom, reg_id, estado_id)
SELECT
    a3.id_3,
    a3.name_3,
    a3.varname_3,
    a3.engtype_3,
    ST_Centroid(a3.geom),
    r.reg_id,
    NULL
FROM public.DEU_adm3 a3
JOIN dw.region r ON r.id_2 = a3.id_2;

-- 4b. distrito - caso City State (directo a estado)
INSERT INTO dw.distrito (id_3, name, varname, tipo, geom, reg_id, estado_id)
SELECT
    a3.id_3,
    a3.name_3,
    a3.varname_3,
    a3.engtype_3,
    ST_Centroid(a3.geom),
    NULL,
    e.estado_id
FROM public.DEU_adm3 a3
JOIN public.DEU_adm2 a2 ON a2.id_2 = a3.id_2
JOIN dw.estado e ON e.id_1 = a2.id_1
WHERE a2.type_2 != 'Regierungsbezirk';

-- 5. road
INSERT INTO dw.road (med_descri, rtt_descri, f_code_desc, geom, pais_id)
SELECT med_descri, rtt_descri, f_code_des, r.geom, p.pais_id
FROM public.DEU_roads r
CROSS JOIN dw.pais p;

-- 6. rail
INSERT INTO dw.rail (fid_rail_d, exs_descri, fco_descri, geom, pais_id)
SELECT fid_rail_d, exs_descri, fco_descri, r.geom, p.pais_id
FROM public.DEU_rails r
CROSS JOIN dw.pais p;

-- 7. warea
INSERT INTO dw.warea (name, f_code_desc, hyc_descri, geom, pais_id)
SELECT w.name, f_code_des, hyc_descri, w.geom, p.pais_id
FROM public.DEU_water_areas_dcw w
CROSS JOIN dw.pais p;

-- 8. river
INSERT INTO dw.river (name, f_code_desc, hyc_descri, geom, pais_id)
SELECT nam, f_code_des, hyc_descri, r.geom, p.pais_id
FROM public.DEU_water_lines_dcw r
CROSS JOIN dw.pais p;

--9. elevation

INSERT INTO dw.elevation (pais_id, rid, rast)
SELECT p.pais_id, a.rid, a.rast
FROM dw.pais p, deu_alt a

--10 poblacion_estado

INSERT INTO dw.poblacion_estado (estado_id, poblacion)
VALUES
    ((SELECT estado_id FROM dw.estado WHERE name = 'Baden-Württemberg'), 11111496),
    ((SELECT estado_id FROM dw.estado WHERE name = 'Bayern'), 13124737),
    ((SELECT estado_id FROM dw.estado WHERE name = 'Berlin'), 3677472),
    ((SELECT estado_id FROM dw.estado WHERE name = 'Brandenburg'), 2520198),
    ((SELECT estado_id FROM dw.estado WHERE name = 'Bremen'), 680130),
    ((SELECT estado_id FROM dw.estado WHERE name = 'Hamburg'), 1906411),
    ((SELECT estado_id FROM dw.estado WHERE name = 'Hessen'), 6243262),
    ((SELECT estado_id FROM dw.estado WHERE name = 'Mecklenburg-Vorpommern'), 1609675),
    ((SELECT estado_id FROM dw.estado WHERE name = 'Niedersachsen'), 8003421),
    ((SELECT estado_id FROM dw.estado WHERE name = 'Nordrhein-Westfalen'), 18077762),
    ((SELECT estado_id FROM dw.estado WHERE name = 'Rheinland-Pfalz'), 4093903),
    ((SELECT estado_id FROM dw.estado WHERE name = 'Saarland'), 990509),
    ((SELECT estado_id FROM dw.estado WHERE name = 'Sachsen'), 4077937),
    ((SELECT estado_id FROM dw.estado WHERE name = 'Sachsen-Anhalt'), 2169253),
    ((SELECT estado_id FROM dw.estado WHERE name = 'Schleswig-Holstein'), 2920850),
    ((SELECT estado_id FROM dw.estado WHERE name = 'Thüringen'), 2120237);


