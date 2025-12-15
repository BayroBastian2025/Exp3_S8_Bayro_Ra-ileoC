------------------------------------------------------------
-- PRY2205_USER2
-- CASO 2: CONTROL DE STOCK DE LIBROS
------------------------------------------------------------

-- 1. Activar el rol
SET ROLE PRY2205_ROL_P;

------------------------------------------------------------
-- 2. Crear sinónimos (acceso a tablas del USER1)
------------------------------------------------------------
CREATE OR REPLACE SYNONYM ALUMNO FOR PRY2205_USER1.ALUMNO;
CREATE OR REPLACE SYNONYM AUTOR FOR PRY2205_USER1.AUTOR;
CREATE OR REPLACE SYNONYM CARRERA FOR PRY2205_USER1.CARRERA;
CREATE OR REPLACE SYNONYM EDITORIAL FOR PRY2205_USER1.EDITORIAL;
CREATE OR REPLACE SYNONYM EJEMPLAR FOR PRY2205_USER1.EJEMPLAR;
CREATE OR REPLACE SYNONYM EMPLEADO FOR PRY2205_USER1.EMPLEADO;
CREATE OR REPLACE SYNONYM ESCUELA FOR PRY2205_USER1.ESCUELA;
CREATE OR REPLACE SYNONYM LIBRO FOR PRY2205_USER1.LIBRO;
CREATE OR REPLACE SYNONYM PRESTAMO FOR PRY2205_USER1.PRESTAMO;

CREATE OR REPLACE SYNONYM DETALLE_PRESTAMO_MENSUAL 
FOR PRY2205_USER1.DETALLE_PRESTAMO_MENSUAL;

CREATE OR REPLACE SYNONYM ERROR_PROCESO_PRESTAMO 
FOR PRY2205_USER1.ERROR_PROCESO_PRESTAMO;

CREATE OR REPLACE SYNONYM RESUMEN_PRESTAMO_MENSUAL 
FOR PRY2205_USER1.RESUMEN_PRESTAMO_MENSUAL;

CREATE OR REPLACE SYNONYM REBAJA_MULTA 
FOR PRY2205_USER1.REBAJA_MULTA;

CREATE OR REPLACE SYNONYM VALOR_MULTA_PRESTAMO 
FOR PRY2205_USER1.VALOR_MULTA_PRESTAMO;

------------------------------------------------------------
-- 3. Secuencia y tabla de control de stock
------------------------------------------------------------
DROP SEQUENCE SEQ_CONTROL_STOCK;
CREATE SEQUENCE SEQ_CONTROL_STOCK
START WITH 1
INCREMENT BY 1
NOCACHE
NOCYCLE;

DROP TABLE CONTROL_STOCK_LIBROS CASCADE CONSTRAINTS;

------------------------------------------------------------
-- 4. Creación de la tabla CONTROL_STOCK_LIBROS (CTAS)
------------------------------------------------------------
CREATE TABLE CONTROL_STOCK_LIBROS AS
SELECT
    ROW_NUMBER() OVER (ORDER BY T1.LIBROID) AS ID_CONTROL,
    T1.LIBROID AS LIBRO_ID,
    T1.NOMBRE_LIBRO,
    T1.TOTAL_EJEMPLARES,
    T1.EN_PRESTAMO,
    T1.DISPONIBLES,
    T1.PORCENTAJE_PRESTAMO,
    T1.STOCK_CRITICO
FROM
(
    SELECT
        L.LIBROID,
        L.NOMBRE_LIBRO,
        COUNT(E.EJEMPLARID) AS TOTAL_EJEMPLARES,

        -- Cantidad de ejemplares en préstamo activo
        SUM(
            CASE
                WHEN P.EJEMPLARID IS NOT NULL THEN 1
                ELSE 0
            END
        ) AS EN_PRESTAMO,

        -- Ejemplares disponibles
        COUNT(E.EJEMPLARID)
        - SUM(
            CASE
                WHEN P.EJEMPLARID IS NOT NULL THEN 1
                ELSE 0
            END
        ) AS DISPONIBLES,

        -- Porcentaje de préstamo
        ROUND(
            CASE
                WHEN COUNT(E.EJEMPLARID) = 0 THEN 0
                ELSE
                    (SUM(CASE WHEN P.EJEMPLARID IS NOT NULL THEN 1 ELSE 0 END)
                     / COUNT(E.EJEMPLARID)) * 100
            END,
        2) AS PORCENTAJE_PRESTAMO,

        -- STOCK CRÍTICO CORRECTO
        -- 'S' si el porcentaje de préstamo es >= 50%
        CASE
            WHEN
                ROUND(
                    CASE
                        WHEN COUNT(E.EJEMPLARID) = 0 THEN 0
                        ELSE
                            (SUM(CASE WHEN P.EJEMPLARID IS NOT NULL THEN 1 ELSE 0 END)
                             / COUNT(E.EJEMPLARID)) * 100
                    END,
                2) >= 50
            THEN 'S'
            ELSE 'N'
        END AS STOCK_CRITICO

    FROM LIBRO L
    JOIN EJEMPLAR E
        ON L.LIBROID = E.LIBROID

    LEFT JOIN PRESTAMO P
        ON E.EJEMPLARID = P.EJEMPLARID
        AND L.LIBROID = P.LIBROID
        AND P.FECHA_ENTREGA IS NULL
        AND P.EMPLEADOID IN (190, 180, 150)
        AND EXTRACT(YEAR FROM P.FECHA_INICIO) =
            (EXTRACT(YEAR FROM SYSDATE) - 2)

    GROUP BY L.LIBROID, L.NOMBRE_LIBRO
) T1
ORDER BY T1.LIBROID;

------------------------------------------------------------
-- 5. Clave primaria
------------------------------------------------------------
ALTER TABLE CONTROL_STOCK_LIBROS
ADD CONSTRAINT CONTROL_STOCK_LIBROS_PK
PRIMARY KEY (ID_CONTROL);

COMMIT;

------------------------------------------------------------
-- 6. Verificación final
------------------------------------------------------------
SELECT *
FROM CONTROL_STOCK_LIBROS
ORDER BY LIBRO_ID;

/*
CASO2:
Este usuario accede a las tablas del USER1 mediante roles y sinónimos.
Se implementa el control de stock de libros calculando ejemplares totales,
prestados y disponibles, determinando stock crítico cuando el porcentaje
de préstamos es igual o superior al 50%.
*/