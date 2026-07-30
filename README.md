# Data Warehouse espacial de Alemania (PostGIS)

Diseño e implementación de un **data warehouse geoespacial** sobre **PostgreSQL + PostGIS**, con un **modelo dimensional en copo de nieve** que integra fuentes espaciales heterogéneas de Alemania (límites administrativos, red vial y ferroviaria, hidrografía y elevación).

## Modelo de datos

Esquema `dw` con una **jerarquía administrativa en copo de nieve** más capas espaciales asociadas al país:

```
pais ──< estado ──< region ──< distrito
  │                              (Point / centroide)
  ├──< road      (MultiLineString)
  ├──< rail      (MultiLineString)
  ├──< warea     (MultiPolygon)   -- áreas de agua
  ├──< river     (MultiLineString)
  └──< elevation (Raster)
estado ──< poblacion_estado
```

- **Jerarquía normalizada (copo de nieve)** `pais → estado → region → distrito`, con claves foráneas que fuerzan la integridad de cada nivel.
- **Caso *City States*:** Berlín, Hamburgo y Bremen no tienen *Regierungsbezirk*, así que sus distritos cuelgan directo del estado (constraint `chk_distrito_parent` + rama de carga dedicada).
- **Elevación como raster PostGIS** (`postgis_raster`), consultable con `ST_Value`.
- **SRID 5243** (ETRS89 / LCC Germany) para cálculos métricos correctos.
- **Índices espaciales GIST** en todas las capas geométricas.

## Contenido

```
01_crear_spatial_dw.sql     # DDL del esquema copo de nieve + carga (ETL desde tablas GADM) + índices
02_consultas_espaciales.sql # consultas analíticas espaciales
```

## Ejemplos de consultas espaciales

- **Elevación por distrito** — `ST_Value` del raster de altitud en el centroide de cada distrito.
- **Ríos que cruzan regiones de gran altura** — combinación de raster (`ST_Value > 900 m`) con `ST_Crosses`.
- **Estados más poblados y su cercanía** — `ST_ShortestLine` / `ST_Distance` entre centroides de estados con más de 10 M de habitantes.
- **Infraestructura cercana al agua** — ferrocarril dentro de un `ST_Buffer` de 20 km del mayor cuerpo de agua del estado más poblado.

## Cómo usarlo

```bash
# requiere PostgreSQL con las extensiones postgis y postgis_raster
# 1) cargar las tablas crudas de Alemania (GADM / DIVA-GIS) en el esquema public
# 2) crear el DW y cargar las dimensiones/capas:
psql -d midb -f 01_crear_spatial_dw.sql
# 3) correr las consultas de ejemplo:
psql -d midb -f 02_consultas_espaciales.sql
```

## Datos

Las cargas crudas (límites administrativos GADM `DEU_adm*`, red vial/ferroviaria, hidrografía DCW y el raster de elevación `DEU_alt`) son **públicas** y no se incluyen por tamaño. Fuente: [GADM](https://gadm.org/) y [DIVA-GIS](https://www.diva-gis.org/).

## Stack

`PostgreSQL` · `PostGIS` · `postgis_raster` · `SQL` · `QGIS` · modelado dimensional (copo de nieve)

---

> Trabajo académico grupal (Maestría en Ciencia de Datos, ITBA). El diseño del esquema y las consultas espaciales de este repositorio corresponden a mi aporte al trabajo.
