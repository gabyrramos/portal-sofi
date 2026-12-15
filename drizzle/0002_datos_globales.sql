-- Globales de G2I: rubros y plantillas. Se copian al negocio al registrarse y la dueña los edita.
-- OJO: las duraciones son valores de partida por validar con el piloto; no hay precios a propósito.
-- Solo salón tiene respaldo de discovery; estética y dental son supuestos del documento de arquitectura.

insert into catalogo.rubros (codigo, nombre) values
  ('salon', 'Salón y barbería'), ('estetica', 'Estética'), ('dental', 'Dental');

insert into catalogo.plantillas_rubro (rubro, servicios, reglas) values
  ('salon',
   '[{"nombre":"Manicure en gel","duracion_min":60},{"nombre":"Pedicure","duracion_min":60},
     {"nombre":"Pestañas","duracion_min":90},{"nombre":"Corte","duracion_min":45},{"nombre":"Tinte","duracion_min":120}]',
   '{"derivar_sintomas":false,"nombre_generico_en_panel":false,"combina_servicios":true,"cobro_anticipado":false,"guardar_texto_libre":true}'),
  ('estetica',
   '[{"nombre":"Evaluación facial","duracion_min":30,"requiere_evaluacion":true},{"nombre":"Limpieza facial","duracion_min":60},
     {"nombre":"Depilación láser","duracion_min":45}]',
   '{"derivar_sintomas":true,"nombre_generico_en_panel":true,"combina_servicios":false,"cobro_anticipado":false,"guardar_texto_libre":true}'),
  ('dental',
   '[{"nombre":"Evaluación","duracion_min":30,"requiere_evaluacion":true},{"nombre":"Limpieza dental","duracion_min":45},
     {"nombre":"Control de ortodoncia","duracion_min":30}]',
   '{"derivar_sintomas":true,"nombre_generico_en_panel":true,"combina_servicios":false,"cobro_anticipado":false,"guardar_texto_libre":false}');
