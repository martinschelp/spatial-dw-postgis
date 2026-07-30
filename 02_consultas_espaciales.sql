SET search_path TO dw, public;

--eleacion por distrito
select d.name, ST_Value(e.rast, d.geom)
from elevation e, distrito d
order by ST_Value(e.rast, d.geom) desc

select r.river_id, d.name, r.name, ST_Length(r.geom)::numeric(18,2), r.geom
from river r, elevation e, distrito d
join region re on re.reg_id = d.reg_id
where st_value(e.rast, d.geom)> 900
AND ST_crosses(r.geom, re.geom)

-- q3

SELECT r.river_id, d.name, r.name, ST_Length(r.geom)::numeric(18,2), r.geom
FROM river r
JOIN region re ON ST_Crosses(r.geom, re.geom)
JOIN distrito d ON d.reg_id = re.reg_id
JOIN elevation e ON true
WHERE ST_Value(e.rast, d.geom) > 900;


--q4


select e1.name, e2.name, p1.poblacion, p2.poblacion, ST_distance(ST_centroid(e1.geom), ST_Centroid(e2.geom)) as distance, ST_shortestline(ST_centroid(e1.geom), ST_Centroid(e2.geom))
from estado e1
join poblacion_estado p1 on e1.estado_id=p1.estado_id
JOIN estado e2 ON e1.estado_id > e2.estado_id
join poblacion_estado p2 on e2.estado_id=p2.estado_id
where e1.estado_id>e2.estado_id
and p1.poblacion > 10000000
and p2.poblacion > 10000000
order by distance desc
limit 1

--q5
WITH pmax as (
select e.estado_id, e.name, p.poblacion
from dw.estado e 
join dw.poblacion_estado p on p.estado_id=e.estado_id
order by poblacion desc
limit 1),
wmax as(
select e.estado_id,e.name as estado, w.warea_id, w.name, st_area(w.geom) as area, w.geom as w_geom, e.geom as e_geom
from dw.warea w
join dw.estado e on st_within(w.geom, e.geom)
where e.estado_id in (SELECT estado_id FROM pmax)
order by area desc
limit 1
)
select r.rail_id,wmax.estado, wmax.name, r.geom,wmax.w_geom, wmax.e_geom, st_buffer(wmax.w_geom, 20000) as buffer
from wmax, dw.rail r
where st_within(r.geom,st_buffer(wmax.w_geom, 20000)) = True



--prueba consultas dylan

SELECT name, ST_Transform(geom, 4326) AS geom, ST_Area(ST_Transform(geom, 4326)::geography) / 1000000 AS area_km2 FROM dw.estado ORDER BY area_km2 DESC;

SELECT 
    road_id,
    rtt_descri AS tipo_camino,
    ST_Transform(geom, 4326) AS geom
FROM dw.road
WHERE rtt_descri IS NOT NULL;

