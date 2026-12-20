-- Dibuja TODOS los sprites de Window Shooter y los guarda como arte/*.aseprite.
--
-- OJO: pisa los .aseprite existentes. Si los editaste a mano, no corras este
-- script: corré exportar.lua, que solo los convierte a PNG.
--
-- Uso, desde la carpeta del proyecto:
--   Aseprite.exe -b --script arte/generar.lua
--   Aseprite.exe -b --script arte/exportar.lua
--
-- Las naves miran hacia la derecha y su centro es el centro del lienzo. El
-- juego agranda todo x2, así que 1 píxel acá son 2 en pantalla.

local DIR = app.fs.joinPath(app.fs.currentPath, "arte")
math.randomseed(7)

-- Herramientas --------------------------------------------------------------

local function C(hex, a)
  return app.pixelColor.rgba(tonumber(hex:sub(1, 2), 16), tonumber(hex:sub(3, 4), 16),
                             tonumber(hex:sub(5, 6), 16), a or 255)
end

local function px(img, x, y, c)
  x, y = math.floor(x + 0.5), math.floor(y + 0.5)
  if x >= 0 and y >= 0 and x < img.width and y < img.height then img:drawPixel(x, y, c) end
end

local function lleno(img, x, y)
  return x >= 0 and y >= 0 and x < img.width and y < img.height
         and app.pixelColor.rgbaA(img:getPixel(x, y)) > 0
end

local function rect(img, x, y, w, h, c)
  for j = y, y + h - 1 do for i = x, x + w - 1 do px(img, i, j, c) end end
end

local function linea(img, x0, y0, x1, y1, c)
  local n = math.max(math.abs(x1 - x0), math.abs(y1 - y0), 1)
  for i = 0, n do px(img, x0 + (x1 - x0) * i / n, y0 + (y1 - y0) * i / n, c) end
end

local function disco(img, cx, cy, r, c)
  for y = math.floor(cy - r), math.ceil(cy + r) do
    for x = math.floor(cx - r), math.ceil(cx + r) do
      if (x - cx) ^ 2 + (y - cy) ^ 2 <= r * r then px(img, x, y, c) end
    end
  end
end

-- Pinta un mapa de letras; con espejo=true la última fila es el eje y se refleja hacia abajo
local function mapa(img, x0, y0, filas, pal, espejo)
  local n = #filas
  for j, fila in ipairs(filas) do
    for i = 1, #fila do
      local c = pal[fila:sub(i, i)]
      if c then
        px(img, x0 + i - 1, y0 + j - 1, c)
        if espejo then px(img, x0 + i - 1, y0 + 2 * n - 1 - j, c) end
      end
    end
  end
end

local function contorno(img, c)
  local orig = img:clone()
  for y = 0, img.height - 1 do
    for x = 0, img.width - 1 do
      if not lleno(orig, x, y) and (lleno(orig, x - 1, y) or lleno(orig, x + 1, y)
         or lleno(orig, x, y - 1) or lleno(orig, x, y + 1)) then img:drawPixel(x, y, c) end
    end
  end
end

-- Llama de motor: sale de (x, cy) hacia la izquierda; pal = {borde, medio, centro}
local LARGOS = { 1.0, 0.6, 0.85, 0.5 }
local function llama(img, x, cy, largo, alto, pal, f)
  local l = largo * LARGOS[(f - 1) % 4 + 1]
  for i = 0, math.floor(l) do
    local t = i / largo
    local h = alto * (1 - i / (l + 1))
    for j = -math.floor(h), math.floor(h) do
      local k = math.abs(j) / (alto + 0.5) + t
      px(img, x - i, cy + j, k < 0.35 and pal[3] or k < 0.75 and pal[2] or pal[1])
    end
  end
end

-- Crea un .aseprite con capas y cuadros; dibujar(f, capas) pinta cada cuadro
local function sprite(nombre, w, h, cuadros, capas, dibujar, ms)
  local s = Sprite(w, h, ColorMode.RGB)
  for _ = 2, cuadros do s:newEmptyFrame() end
  local lay = {}
  for i, n in ipairs(capas) do
    lay[n] = i == 1 and s.layers[1] or s:newLayer()
    lay[n].name = n
  end
  for f = 1, cuadros do
    local imgs = {}
    for _, n in ipairs(capas) do imgs[n] = Image(w, h, ColorMode.RGB) end
    dibujar(f, imgs)
    for _, n in ipairs(capas) do s:newCel(lay[n], f, imgs[n], Point(0, 0)) end
    s.frames[f].duration = (ms or 80) / 1000
  end
  s:saveAs(app.fs.joinPath(DIR, nombre .. ".aseprite"))
  s:close()
end

local OSCURO = C("0a0a16")
local AZUL = { C("1b4fd8"), C("3fb4ff"), C("e8fbff") }
local FUEGO = { C("b5301c"), C("ff8a2a"), C("fff0a0") }
local VIOLETA = { C("5a22a8"), C("b060ff"), C("f4dcff") }
local VERDE = { C("157a52"), C("3fe08a"), C("e2ffe0") }
local HIELO = { C("3c5ca8"), C("8ec4ff"), C("ffffff") }

-- Naves ---------------------------------------------------------------------

sprite("jugador", 31, 17, 4, { "motor", "nave" }, function(f, L)
  llama(L.motor, 9, 8, 8, 2, AZUL, f)
  mapa(L.nave, 9, 3, {
    "ll............",
    "lmll..........",
    ".mmmll........",
    ".dmmmmll......",
    "..dmmmmmll....",
    "..ddmhwwhmmll.",
  }, { l = C("7fe0ff"), m = C("2fb0f4"), d = C("1668c0"), h = C("bff2ff"), w = C("0c2a5e") }, true)
  contorno(L.nave, C("ffffff"))
end)

local function enemigo(nombre, w, h, x0, filas, pal, motor)
  sprite(nombre, w, h, 4, { "motor", "nave" }, function(f, L)
    if motor then
      for _, dy in ipairs(motor.ys or { 0 }) do
        llama(L.motor, motor.x, (h - 1) / 2 + dy, motor.largo, motor.alto, motor.pal, f)
      end
    end
    mapa(L.nave, x0, (h - 1) / 2 - #filas + 1, filas, pal, true)
    contorno(L.nave, pal.borde or OSCURO)
  end)
end

enemigo("normal", 25, 17, 6, {
  "....ddmmm....",
  "..ddmmmlll...",
  ".dmmmmmdmll..",
  ".dmmdd...ml..",
  "..dmmmdd..l..",
  "..kdmllmmd...",
  "..kdmlCCcmd..",
}, { k = C("3a0c1c"), d = C("8e1f36"), m = C("dc3c46"), l = C("ff8270"), c = C("ffb43c"), C = C("fff3b0"),
     borde = C("2a0812") }, { x = 7, largo = 5, alto = 1, pal = FUEGO })

enemigo("rapido", 25, 13, 6, {
  "ddm..........",
  ".dmmm........",
  "..ddmmm......",
  ".kdmmllmmm...",
  "kkdmlhCChllmm",
}, { k = C("44200c"), d = C("a8501c"), m = C("f09a34"), l = C("ffcc66"), h = C("ffe9a8"), C = C("5a1414"),
     borde = C("2c1206") }, { x = 6, largo = 6, alto = 1, pal = FUEGO })

enemigo("tanque", 33, 25, 4, {
  "......kkkkkkkkk........",
  "....kkgGGGGGGGgkk......",
  "...kggGGGGGGGGGGgk.....",
  "..kdddddddddddddddk....",
  ".kdmmmmmmmmmmmmmmmmdk..",
  ".kdmmmllllllllmmmmmmdk.",
  "kkdmmlldddddddllmmmmdk.",
  "kgdmmldkkkkkkkdlmmmmmdk",
  "kgdmmldkccccckdlmmGGGGG",
  "kgdmmldkcCCCckdlmggggGG",
  "kgdmmldkcCwCckdlmggggkk",
}, { k = C("22103c"), d = C("56309a"), m = C("8a54d4"), l = C("c08cff"), g = C("4c4c6c"), G = C("9a9ac0"),
     c = C("a01c78"), C = C("ff5ac0"), w = C("ffffff"), borde = C("120822") },
  { x = 3, largo = 3, alto = 2, pal = VIOLETA, ys = { -5, 5 } })

enemigo("divisor", 25, 21, 4, {
  "......dddd.......",
  "....ddmmmmdd.....",
  "...dmmllllmmd....",
  "..dmmlhhllmmmd...",
  ".dmmlhhllmmmmmd..",
  ".dmmllllmkkkmmd..",
  ".dmmmmmmkCCckmmd.",
  "..ddmmmmmkkkmmd..",
  "....cCcCcCcCc....",
}, { k = C("0a3040"), d = C("14707a"), m = C("2cb8b4"), l = C("74ecd4"), h = C("d8fff0"),
     c = C("ffd84a"), C = C("fffbd0"), borde = C("06222c") })

enemigo("divisor_chico", 17, 13, 3, {
  "...ddddd...",
  ".ddmmmmmd..",
  ".dmlllmmmd.",
  "dmmlhlmkkmd",
  "dmmlllkCCkm",
  "dmmmmmkCwkm",
}, { k = C("0a3040"), d = C("14707a"), m = C("2cb8b4"), l = C("74ecd4"), h = C("d8fff0"),
     C = C("ffd84a"), w = C("ffffff"), borde = C("06222c") })

enemigo("escolta", 19, 19, 2, {
  ".kkkkkkkkkkkkk.",
  "kGGGGGGGGGGGGGk",
  "kGggggggggggggk",
  "kGgwgggggggwggk",
  "kGggkkkkkkkgggk",
  "kGggkdddddkgggk",
  "kGggkdmmmdkgggk",
  "kGggkdmCmdkgggk",
}, { k = C("2c3448"), G = C("ccd8ea"), g = C("8896ae"), w = C("e8f0ff"), d = C("146040"), m = C("3cc86a"),
     C = C("e2ffe0"), borde = C("10141e") })

-- Kamikaze: cuadro 1 normal, cuadro 2 rojo intenso (el juego los alterna para que titile)
sprite("kamikaze", 25, 17, 2, { "brillo", "motor", "nave" }, function(f, L)
  local rojo = f == 2
  llama(L.motor, 7, 8, 5, 1, FUEGO, f)
  mapa(L.nave, 6, 3, {
    "dmm..........",
    ".dmmm........",
    "..ddmmm......",
    "...kdmyyym...",
    "..kdmyCCyymm.",
    "..kdmyCwCyyml",
  }, rojo and { k = C("7a0000"), d = C("c80010"), m = C("ff1919"), l = C("ff8080"), y = C("ff5050"),
                C = C("ffd0d0"), w = C("ffffff") }
     or { k = C("3c1408"), d = C("a03a14"), m = C("ff7828"), l = C("ffd090"), y = C("ffc840"),
          C = C("501010"), w = C("ff3030") }, true)
  contorno(L.nave, rojo and C("ffb0b0") or C("301008"))
  if rojo then
    for a = 0, 359, 3 do
      local x, y = 12 + 8 * math.cos(math.rad(a)), 8 + 8 * math.sin(math.rad(a))
      px(L.brillo, x, y, C("ff1919", 170))
    end
  end
end)

-- Francotirador: cuadro 1 normal; 2 a 4, el cañón se va cargando mientras apunta
sprite("francotirador", 37, 13, 4, { "motor", "nave", "carga" }, function(f, L)
  llama(L.motor, 11, 6, 4, 1, HIELO, f)
  mapa(L.nave, 10, 2, {
    "ddm..................",
    ".dmmm................",
    "..dmmmll.............",
    ".kdmmlllgggg.........",
    "kkdmlCClGGGGGGGGGGGGc",
  }, { k = C("1c2444"), d = C("5468a0"), m = C("a4b8e8"), l = C("e4ecff"), g = C("4a5474"), G = C("8c98bc"),
       C = C("ff3c3c"), c = C("ff5a5a") }, true)
  contorno(L.nave, C("10142a"))
  if f > 1 then
    disco(L.carga, 31, 6, f - 1, C("ff4646", 200))
    disco(L.carga, 31, 6, math.max(0.5, f - 2.4), C("ffffff"))
    linea(L.carga, 19, 6, 31, 6, f == 4 and C("ffffff") or C("ff8a8a"))
  end
end)

-- Jefe: casco dentado con un ojo que late
sprite("jefe", 53, 53, 4, { "motor", "casco", "ojo" }, function(f, L)
  local c = 26
  llama(L.motor, 8, c - 8, 7, 2, VERDE, f)
  llama(L.motor, 8, c + 8, 7, 2, VERDE, f + 1)
  for y = 0, 52 do
    for x = 0, 52 do
      local dx, dy = x - c, y - c
      local r, a = math.sqrt(dx * dx + dy * dy), math.atan(dy, dx)
      local diente = math.cos(8 * a)
      local R = diente > 0.25 and 19.5 or 17
      local col
      if r <= R then
        if r > R - 1.6 then col = C("1c7a3c")
        elseif r > 13.2 then
          col = diente > 0.85 and C("8cf08c") or diente > 0.25 and C("46c85e") or C("2a9c4c")
        elseif r > 11.8 then col = C("0c3020")
        elseif r > 10.2 then col = C("a4ff9c")
        elseif r > 8.4 then col = C("3cb85a")
        else col = C("082018") end
      end
      if col then px(L.casco, x, y, col) end
    end
  end
  -- Colmillos delanteros y remaches
  for _, s in ipairs({ -1, 1 }) do
    for i = 0, 6 do
      linea(L.casco, c + 13 + i, c + s * (10 - i), c + 13 + i, c + s * (12 - i), i > 3 and C("f0ffe0") or C("bcd8a0"))
    end
    for _, g in ipairs({ 67, 112, 157 }) do
      px(L.casco, c + 15 * math.cos(math.rad(g)), c + s * 15 * math.sin(math.rad(g)), C("d8ffd0"))
    end
  end
  contorno(L.casco, C("04140c"))
  local pulso = ({ 6, 6.6, 7.2, 6.6 })[f]
  disco(L.ojo, c, c, pulso, C("d82848"))
  disco(L.ojo, c + 0.5, c, pulso - 1.4, C("ff7a3c"))
  disco(L.ojo, c + 1, c, pulso - 2.8, C("ffe66a"))
  rect(L.ojo, c + 1, c - 3, 2, 7, C("200410"))
  rect(L.ojo, c - 2, c - 3, 2, 2, C("ffffff"))
end, 130)

-- Marca rosa de los enemigos que disparan
sprite("tirador", 7, 7, 2, { "nucleo" }, function(f, L)
  disco(L.nucleo, 3, 3, 3, C("8c1450"))
  disco(L.nucleo, 3, 3, 2, f == 1 and C("ff5aa0") or C("ff8cc0"))
  px(L.nucleo, 3, 3, C("ffffff"))
  px(L.nucleo, 2, 2, C("ffffff"))
end, 160)

-- Auras de élite, una por tamaño de enemigo (el número es el radio en el juego)
for _, radio in ipairs({ 9, 11, 12, 13, 17, 22 }) do
  local R = math.floor((radio + 9) / 2)
  local w = 2 * R + 7
  sprite("aura_" .. radio, w, w, 4, { "aura" }, function(f, L)
    local c = (w - 1) / 2
    for g = 0, 359, 2 do
      local fase = (g + f * 22.5) % 90
      local t = math.rad(g)
      local col = fase < 22 and C("fff6c0") or fase < 50 and C("ffd23c") or fase < 68 and C("c87c14", 190)
      if col then px(L.aura, c + R * math.cos(t), c + R * math.sin(t), col) end
    end
    for k = 0, 3 do  -- destellos que giran
      local t = math.rad(k * 90 - f * 22.5 + 11)
      local x, y = c + R * math.cos(t), c + R * math.sin(t)
      px(L.aura, x, y, C("ffffff"))
      for _, d in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do
        px(L.aura, x + d[1], y + d[2], C("ffe68c"))
      end
    end
  end, 90)
end

-- Capas de escudo alrededor de la nave
for i, R in ipairs({ 11, 14, 17 }) do
  local w = 2 * R + 3
  sprite("escudo_" .. i, w, w, 4, { "escudo" }, function(f, L)
    local c = R + 1
    for y = 0, w - 1 do
      for x = 0, w - 1 do
        local r = math.sqrt((x - c) ^ 2 + (y - c) ^ 2)
        local g = (math.deg(math.atan(y - c, x - c)) + 360 - f * 30 * (i % 2 == 0 and -1 or 1)) % 120
        if r <= R + 0.4 and r > R - 0.7 then
          px(L.escudo, x, y, g < 30 and C("ffffff") or g < 75 and C("82ffdc") or C("2aa898", 200))
        elseif r <= R - 0.7 and r > R - 2 then px(L.escudo, x, y, C("82ffdc", 55)) end
      end
    end
  end, 90)
end

-- Balas ---------------------------------------------------------------------

sprite("bala", 11, 5, 2, { "bala" }, function(f, L)
  mapa(L.bala, 0, 0, {
    ".....ooooo.",
    f == 1 and "..ooyyyyyyo" or "...oyyyyyyo",
    f == 1 and "ooyyyywwwwy" or ".ooyyywwwwy",
  }, { o = C("ff9a28", 150), y = C("ffe05a"), w = C("ffffff") }, true)
end)
sprite("bala_enemiga", 9, 9, 2, { "bala" }, function(f, L)
  disco(L.bala, 4, 4, f == 1 and 3.2 or 4, C("ff3c8c", 90))
  disco(L.bala, 4, 4, 2.3, C("ff5aa0"))
  disco(L.bala, 4, 4, 1, C("ffffff"))
end, 120)
sprite("bala_franco", 17, 5, 2, { "bala" }, function(f, L)
  linea(L.bala, f == 1 and 0 or 3, 2, 12, 2, C("ff4646", 180))
  linea(L.bala, 6, 1, 12, 1, C("ff4646", 130))
  linea(L.bala, 6, 3, 12, 3, C("ff4646", 130))
  rect(L.bala, 11, 1, 4, 3, C("ffd0d0"))
  linea(L.bala, 9, 2, 16, 2, C("ffffff"))
end)

-- Efectos -------------------------------------------------------------------

sprite("explosion", 48, 48, 8, { "explosion" }, function(f, L)
  math.randomseed(21)
  local bultos = {}
  for i = 1, 11 do
    local t = i * 2 * math.pi / 11 + math.random() * 0.5
    bultos[i] = { math.cos(t), math.sin(t), 0.6 + math.random() * 0.5, 4 + math.random() * 4 }
  end
  local t = (f - 1) / 7
  local avance = 1 - (1 - t) ^ 2
  for _, capa in ipairs({ { 1.25, "7a1e1e" }, { 1.0, "e0481e" }, { 0.75, "ff9c2c" }, { 0.5, "ffe878" }, { 0.28, "ffffff" } }) do
    local k = capa[1] - t * 1.1
    if k > 0 then
      for _, b in ipairs(bultos) do
        disco(L.explosion, 23.5 + b[1] * b[3] * 17 * avance, 23.5 + b[2] * b[3] * 17 * avance,
              b[4] * k * (f == 1 and 0.8 or 1.1), C(capa[2], t > 0.6 and 200 or 255))
      end
      if t < 0.5 then disco(L.explosion, 23.5, 23.5, 13 * k * (0.5 + avance), C(capa[2])) end
    end
  end
  if t > 0.35 then  -- el centro se vacía
    local hueco = (t - 0.35) * 19
    for y = 0, 47 do for x = 0, 47 do
      if (x - 23.5) ^ 2 + (y - 23.5) ^ 2 < hueco * hueco then L.explosion:drawPixel(x, y, 0) end
    end end
  end
end, 50)

-- Chispa blanca: el juego la tiñe con el color de lo que explotó
sprite("chispa", 7, 7, 4, { "chispa" }, function(f, L)
  local r = 4 - f
  if r == 0 then px(L.chispa, 3, 3, C("ffffff")) return end
  linea(L.chispa, 3 - r, 3, 3 + r, 3, C("c8c8c8"))
  linea(L.chispa, 3, 3 - r, 3, 3 + r, C("c8c8c8"))
  disco(L.chispa, 3, 3, r * 0.6, C("ffffff"))
end)

sprite("flecha", 13, 11, 2, { "flecha" }, function(f, L)
  mapa(L.flecha, f, 1, { "ll.......", "lmmm.....", ".dmmmm...", ".ddmmmmm.", "..ddmmmml" },
       { l = C("7fe0ff"), m = C("2fb0f4"), d = C("1668c0") }, true)
  contorno(L.flecha, C("ffffff"))
end, 200)

-- Fondo ---------------------------------------------------------------------

local function ruido(periodo, celdas)  -- ruido suave que se repite sin costuras
  local g = {}
  for i = 0, celdas * celdas - 1 do g[i] = math.random() end
  return function(x, y)
    local fx, fy = x / periodo * celdas, y / periodo * celdas
    local x0, y0 = math.floor(fx), math.floor(fy)
    local tx, ty = fx - x0, fy - y0
    tx, ty = tx * tx * (3 - 2 * tx), ty * ty * (3 - 2 * ty)
    local function v(a, b) return g[(b % celdas) * celdas + a % celdas] end
    return (v(x0, y0) * (1 - tx) + v(x0 + 1, y0) * tx) * (1 - ty)
         + (v(x0, y0 + 1) * (1 - tx) + v(x0 + 1, y0 + 1) * tx) * ty
  end
end
local BAYER = { 0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5 }
local function trama(x, y) return (BAYER[(y % 4) * 4 + x % 4 + 1] + 0.5) / 16 - 0.5 end

math.randomseed(40)
sprite("fondo", 256, 256, 1, { "nebulosa" }, function(_, L)
  local a, b, c, d = ruido(256, 3), ruido(256, 7), ruido(256, 15), ruido(256, 4)
  local violeta = { C("0a0c18"), C("0d0d20"), C("120f2a"), C("191236"), C("221542") }
  local azul = { C("0a0c18"), C("0a0f20"), C("0b142c"), C("0d1b3a"), C("102448") }
  for y = 0, 255 do
    for x = 0, 255 do
      local n = a(x, y) * 0.55 + b(x, y) * 0.3 + c(x, y) * 0.15
      local i = math.floor((n - 0.38) * 11 + trama(x, y) * 0.9) + 1
      local pal = d(x, y) + trama(x, y) * 0.2 > 0.5 and violeta or azul
      L.nebulosa:drawPixel(x, y, pal[math.max(1, math.min(5, i))])
    end
  end
end)

-- Estrellas: cada archivo tiene 4 cuadros de titileo
sprite("estrella_1", 3, 3, 4, { "e" }, function(f, L)
  px(L.e, 1, 1, C(({ "8c96b4", "a0aac8", "6e7896", "a0aac8" })[f]))
end, 300)
sprite("estrella_2", 5, 5, 4, { "e" }, function(f, L)
  local r = ({ 0, 1, 1, 0 })[f]
  for _, d in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do
    if r > 0 then px(L.e, 2 + d[1], 2 + d[2], C("5070b4")) end
  end
  px(L.e, 2, 2, C("dce8ff"))
end, 300)
sprite("estrella_3", 9, 9, 4, { "e" }, function(f, L)
  local r = ({ 2, 3, 4, 3 })[f]
  linea(L.e, 4 - r, 4, 4 + r, 4, C("3c5aa0"))
  linea(L.e, 4, 4 - r, 4, 4 + r, C("3c5aa0"))
  linea(L.e, 3, 4, 5, 4, C("a0c8ff"))
  linea(L.e, 4, 3, 4, 5, C("a0c8ff"))
  px(L.e, 4, 4, C("ffffff"))
end, 300)

-- Decorado: apagado a propósito, para que no se confunda con enemigos
local function planeta(nombre, tam, r, pal, anillo)
  sprite(nombre, tam, tam, 1, { "planeta" }, function(_, L)
    local c = (tam - 1) / 2
    local n = ruido(64, 6)
    local function aro(delante)
      for g = 0, 359 do
        local t = math.rad(g)
        if (math.sin(t) > 0) == delante then
          for k = 0, 2 do
            local x, y = (r * 1.55 + k) * math.cos(t), (r * 1.55 + k) * 0.28 * math.sin(t)
            px(L.planeta, c + x * 0.94 + y * 0.34, c + y * 0.94 - x * 0.34, k == 1 and pal[3] or pal[2])
          end
        end
      end
    end
    if anillo then aro(false) end
    for y = 0, tam - 1 do
      for x = 0, tam - 1 do
        local dx, dy = (x - c) / r, (y - c) / r
        if dx * dx + dy * dy <= 1 then
          local luz = 0.5 - (dx + dy) * 0.42 + (n(x + dy * 5, y * 2.5) - 0.5) * 0.5 + trama(x, y) * 0.25
          px(L.planeta, x, y, pal[math.max(1, math.min(4, math.floor(luz * 4) + 1))])
        end
      end
    end
    if anillo then aro(true) end
  end)
end
planeta("planeta_1", 62, 18, { C("140e28"), C("241840"), C("38265c"), C("503878") }, true)
planeta("planeta_2", 38, 17, { C("0a1628"), C("10263e"), C("183a56"), C("24526c") }, false)
planeta("planeta_3", 20, 8, { C("20121c"), C("38202a"), C("523038"), C("6e4444") }, false)

-- Interfaz ------------------------------------------------------------------

local function corazon(img, x, y)
  mapa(img, x, y, { ".dd...dd.", "dhmd.dmmd", "dhhmdmmmd", "dmmmmmmmd", "dmmmmmmmd", ".dmmmmmd.", "..dmmmd..", "...dmd...", "....d...." },
       { d = C("8c1438"), m = C("f03c5a"), h = C("ffb4be") })
end
local function escudito(img, x, y)
  mapa(img, x, y, { "ccccccccc", "cllhmmmmc", "clhmmmmdc", "cllmmmmdc", "clmmmmmdc", ".clmmmdc.", "..cmmdc..", "...cdc...", "....c...." },
       { c = C("d8fff4"), l = C("a0ffe6"), h = C("ffffff"), m = C("3cc8aa"), d = C("1c8474") })
end
sprite("vida", 9, 9, 1, { "icono" }, function(_, L) corazon(L.icono, 0, 0) end)
sprite("escudo_icono", 9, 9, 1, { "icono" }, function(_, L) escudito(L.icono, 0, 0) end)

local function icono(nombre, dibujar)
  sprite("mejora_" .. nombre, 18, 18, 1, { "icono" }, function(_, L)
    dibujar(L.icono)
    contorno(L.icono, C("0a0c1c"))
  end)
end
local AM, NA, BL, CE, RO, TU = C("ffe05a"), C("ff9a28"), C("ffffff"), C("4cc4ff"), C("f03c5a"), C("82ffdc")
local function flechita(img, x0, y0, x1, y1, c, punta)  -- trazo con la punta marcada
  linea(img, x0, y0, x1, y1, c)
  linea(img, x0, y0 + 1, x1, y1 + 1, c)
  rect(img, math.floor(x1 - 1), math.floor(y1 - 1), 3, 4, punta)
end
icono("cadencia", function(g)
  for i, c in ipairs({ NA, AM, BL }) do
    local x = 1 + (i - 1) * 5
    for k = 0, 1 do linea(g, x + k, 3, x + k + 5, 8, c) linea(g, x + k, 14, x + k + 5, 9, c) end
  end
end)
icono("multidisparo", function(g)
  flechita(g, 2, 7, 13, 2, NA, BL) flechita(g, 2, 9, 13, 14, NA, BL) flechita(g, 2, 8, 14, 8, AM, BL)
end)
icono("perforacion", function(g)
  disco(g, 8, 8.5, 5.5, C("8e1f36")) disco(g, 8, 8.5, 4.5, C("dc3c46")) disco(g, 8, 8.5, 2.3, C("2a0812"))
  rect(g, 1, 8, 14, 2, AM)
  for i = 0, 3 do linea(g, 13 + i, 5 + i, 13 + i, 12 - i, i == 0 and AM or BL) end
end)
icono("critico", function(g)
  for k = 0, 7 do
    local t, r = math.rad(k * 45), k % 2 == 0 and 8 or 5.5
    linea(g, 8.5, 8.5, 8.5 + r * math.cos(t), 8.5 + r * math.sin(t), k % 2 == 0 and AM or NA)
  end
  disco(g, 8.5, 8.5, 4, NA) disco(g, 8.5, 8.5, 3, AM) disco(g, 8.5, 8.5, 1.5, BL)
end)
icono("escudo", function(g)
  for y = 0, 14 do
    local m = y < 8 and 6 or 6 - (y - 7) * 0.85
    for x = -6, 6 do
      if math.abs(x) <= m + 0.3 then
        px(g, 8 + x, 1 + y, (math.abs(x) > m - 0.8 or y == 0) and BL or x < 0 and TU or C("2cae98"))
      end
    end
  end
end)
icono("rebote", function(g)
  local p = { { 2, 13 }, { 6, 4 }, { 10, 13 }, { 14, 4 } }
  for i = 1, 3 do
    linea(g, p[i][1], p[i][2], p[i + 1][1], p[i + 1][2], AM)
    linea(g, p[i][1] + 1, p[i][2], p[i + 1][1] + 1, p[i + 1][2], AM)
  end
  disco(g, 6, 4, 1.5, RO) disco(g, 10, 13, 1.5, RO) disco(g, 14.5, 4, 2, BL)
end)
icono("reaccion", function(g)
  linea(g, 8, 8, 3, 3, NA) linea(g, 8, 8, 14, 4, NA) linea(g, 8, 8, 12, 14, NA)
  disco(g, 8, 8, 4.5, C("e0481e")) disco(g, 8, 8, 3, NA) disco(g, 8, 8, 1.5, BL)
  for _, q in ipairs({ { 3, 3 }, { 14, 4 }, { 12, 14 } }) do disco(g, q[1], q[2], 2, C("e0481e")) disco(g, q[1], q[2], 1, AM) end
end)
icono("velocidad", function(g)
  mapa(g, 7, 4, { "bb.......", "bccb.....", ".bcccb...", ".bccccccb", "..bcwwccc" }, { b = BL, c = CE, w = C("0c2a5e") }, true)
  rect(g, 1, 5, 5, 1, CE) rect(g, 3, 8, 4, 1, BL) rect(g, 1, 11, 5, 1, CE)
end)
icono("vida", function(g)
  corazon(g, 2, 5)
  rect(g, 12, 1, 2, 6, BL) rect(g, 10, 3, 6, 2, BL)
end)
icono("recarga", function(g)
  escudito(g, 4, 5)
  for a = 200, 490, 4 do
    local t = math.rad(a)
    px(g, 8.4 + 7.4 * math.cos(t), 8.6 + 7.4 * math.sin(t), CE)
  end
  mapa(g, 0, 4, { "..c..", ".ccc.", "ccccc" }, { c = BL })
end)
icono("division", function(g)
  rect(g, 1, 8, 7, 2, AM)
  flechita(g, 7, 8, 13, 3, NA, BL) flechita(g, 7, 8, 13, 13, NA, BL)
  disco(g, 7, 8.5, 2, BL)
end)

-- Marcos elásticos: el juego estira el medio y deja fijas las esquinas (8 px).
-- Cuadro 1: normal. Cuadro 2: con el mouse encima.
local function marco(nombre, claro, medio, oscuro)
  sprite(nombre, 24, 24, 2, { "marco" }, function(f, L)
    local g = L.marco
    local fondo, borde = f == 1 and C("161b33") or C("2a3460"), f == 1 and medio or claro
    rect(g, 1, 1, 22, 22, fondo)
    rect(g, 2, 2, 20, 4, f == 1 and C("1e2545") or C("36427a"))
    for i = 2, 21 do
      px(g, i, 0, borde) px(g, i, 23, oscuro) px(g, 0, i, borde) px(g, 23, i, oscuro)
    end
    px(g, 1, 1, claro) px(g, 22, 1, borde) px(g, 1, 22, borde) px(g, 22, 22, oscuro)
    for _, q in ipairs({ { 2, 2 }, { 21, 2 }, { 2, 21 }, { 21, 21 } }) do  -- esquinas reforzadas
      local sx, sy = q[1] < 12 and 1 or -1, q[2] < 12 and 1 or -1
      for k = 0, 3 do px(g, q[1] + sx * k, q[2], medio) px(g, q[1], q[2] + sy * k, medio) end
      px(g, q[1], q[2], claro)
    end
  end)
end
marco("marco_comun", C("b4dcff"), C("5aa0fa"), C("284f9c"))
marco("marco_rara", C("fff4b4"), C("f0c850"), C("96701c"))
marco("marco_legendaria", C("ecc8ff"), C("b96ef5"), C("5e2c94"))
marco("marco_mitica", C("ffc0b4"), C("f54646"), C("8c1628"))
marco("boton", C("ffffff"), C("5ac8fa"), C("2070a8"))

sprite("riel", 12, 6, 2, { "riel" }, function(f, L)  -- 1: vacío, 2: lleno
  rect(L.riel, 1, 0, 10, 6, f == 1 and C("3c4a70") or C("bff2ff"))
  rect(L.riel, 0, 1, 12, 4, f == 1 and C("3c4a70") or C("bff2ff"))
  rect(L.riel, 1, 1, 10, 4, f == 1 and C("141a30") or C("2fb0f4"))
  if f == 2 then rect(L.riel, 1, 3, 10, 2, C("1c84d0")) end
end)
sprite("perilla", 11, 11, 2, { "perilla" }, function(f, L)
  disco(L.perilla, 5, 5, f == 1 and 4.3 or 5.3, C("2fb0f4"))
  disco(L.perilla, 5, 5, f == 1 and 3.2 or 4.2, C("ffffff"))
  disco(L.perilla, 5, 5, 1.4, C("2fb0f4"))
end)

-- Logo con letras de 5x7 agrandadas
local LETRAS = {
  W = { "#...#", "#...#", "#...#", "#.#.#", "#.#.#", "##.##", "#...#" },
  I = { "#####", "..#..", "..#..", "..#..", "..#..", "..#..", "#####" },
  N = { "#...#", "##..#", "##..#", "#.#.#", "#..##", "#..##", "#...#" },
  D = { "####.", "#...#", "#...#", "#...#", "#...#", "#...#", "####." },
  O = { ".###.", "#...#", "#...#", "#...#", "#...#", "#...#", ".###." },
  S = { ".####", "#....", "#....", ".###.", "....#", "....#", "####." },
  H = { "#...#", "#...#", "#...#", "#####", "#...#", "#...#", "#...#" },
  T = { "#####", "..#..", "..#..", "..#..", "..#..", "..#..", "..#.." },
  E = { "#####", "#....", "#....", "####.", "#....", "#....", "#####" },
  R = { "####.", "#...#", "#...#", "####.", "#.#..", "#..#.", "#...#" },
}
local function palabra(img, txt, x0, y0, e, tonos)
  for i = 1, #txt do
    for j, fila in ipairs(LETRAS[txt:sub(i, i)]) do
      for k = 1, 5 do
        if fila:sub(k, k) == "#" then
          for dy = 0, e - 1 do
            local y = (j - 1) * e + dy
            rect(img, x0 + (i - 1) * 6 * e + (k - 1) * e, y0 + y, e, 1, tonos[math.floor(y / (7 * e) * #tonos) + 1])
          end
        end
      end
    end
  end
end
sprite("logo", 132, 46, 1, { "sombra", "letras" }, function(_, L)
  palabra(L.letras, "WINDOW", 31, 2, 2, { C("ffffff"), C("bff2ff"), C("7fe0ff") })
  palabra(L.letras, "SHOOTER", 5, 21, 3, { C("e8fbff"), C("8ce4ff"), C("3fb4ff"), C("2488e8"), C("1b5ed0") })
  contorno(L.letras, C("14266e"))
  for y = 0, 43 do for x = 0, 129 do
    if lleno(L.letras, x, y) then px(L.sombra, x + 1, y + 2, C("1b2f8c")) end
  end end
end)

print("sprites generados en " .. DIR)
