-- Ícono de la aplicación: la nave saliendo de una ventana.
--
-- Dibuja icono_16, icono_24 e icono_32.aseprite SOLO si no existen, y con ellos
-- arma image.ico (16, 24, 32, 48, 64, 128 y 256 px). Para cambiar el ícono a mano,
-- editá esos tres archivos y volvé a correr este script: no los pisa.
--
-- Uso, desde la carpeta del proyecto:
--   Aseprite.exe -b --script arte/icono/icono.lua

local RAIZ = app.fs.currentPath
local DIR = app.fs.joinPath(RAIZ, "arte", "icono")
local pc = app.pixelColor

local function C(hex)
  return pc.rgba(tonumber(hex:sub(1, 2), 16), tonumber(hex:sub(3, 4), 16), tonumber(hex:sub(5, 6), 16), 255)
end
local function px(g, x, y, c)
  if x >= 0 and y >= 0 and x < g.width and y < g.height then g:drawPixel(x, y, c) end
end
local function rect(g, x, y, w, h, c)
  for j = y, y + h - 1 do for i = x, x + w - 1 do px(g, i, j, c) end end
end
local function lleno(g, x, y)
  return x >= 0 and y >= 0 and x < g.width and y < g.height and pc.rgbaA(g:getPixel(x, y)) > 0
end

-- Medidas de cada tamaño: ventana (x, y, ancho, alto, barra) y nave (centro, largo)
local DISENIO = {
  [16] = { v = { 0, 3, 13, 13, 3 }, n = { 9, 6, 6.4 }, botones = false },
  [24] = { v = { 0, 5, 19, 19, 4 }, n = { 14, 9, 9 }, botones = true },
  [32] = { v = { 1, 6, 25, 25, 5 }, n = { 19, 12, 12 }, botones = true },
}

local function ventana(g, t, d)
  local x, y, w, h, barra = table.unpack(d.v)
  rect(g, x, y, w, h, C("2fb0f4"))                            -- borde
  rect(g, x + 1, y + 1, w - 2, barra - 1, C("1b5ed0"))        -- barra de título
  rect(g, x + 1, y + barra, w - 2, h - barra - 1, C("0d0d20"))  -- espacio
  for j = y + barra, y + h - 2 do                             -- nebulosa
    for i = x + 1, x + w - 2 do
      local k = (i - x) / w + (j - y) / h + ((i + j) % 2) * 0.14
      if k > 1.5 then px(g, i, j, C("3a1f6e")) elseif k > 1.2 then px(g, i, j, C("22153f")) end
    end
  end
  for _, q in ipairs({ { 0, 0 }, { w - 1, 0 }, { 0, h - 1 }, { w - 1, h - 1 } }) do  -- esquinas redondeadas
    g:drawPixel(x + q[1], y + q[2], 0)
  end
  if d.botones then
    for k, c in ipairs({ "ff5a6e", "ffd84a", "3fe08a" }) do
      local lado = t == 32 and 2 or 1
      rect(g, x + 2 + (k - 1) * (lado + 1), y + (t == 32 and 2 or 2), lado, lado, C(c))
    end
  end
  local e = t / 32
  for _, q in ipairs({ { 5, 15 }, { 21, 27 }, { 4, 26 }, { 22, 19 } }) do
    if t > 16 then px(g, math.floor(q[1] * e), math.floor(q[2] * e), C("a0c8ff")) end
  end
end

local function nave(g, t, d)
  local cx, cy, L = table.unpack(d.n)
  local cuerpo, fuego = Image(t, t, ColorMode.RGB), Image(t, t, ColorMode.RGB)
  for y = 0, t - 1 do
    for x = 0, t - 1 do
      local a = ((x - cx) - (y - cy)) / math.sqrt(2)   -- hacia la punta (arriba a la derecha)
      local s = ((x - cx) + (y - cy)) / math.sqrt(2)   -- hacia los costados
      local m = math.abs(s)
      if m <= (L - a) * 0.40 and a >= -L * 0.28 - m * 0.6 then
        local c = s < -0.4 and "7fe0ff" or s > 0.4 and "1f86dc" or "bff2ff"
        if t > 16 and m < L * 0.13 and a > -L * 0.05 and a < L * 0.36 then c = "0c2a5e" end
        px(cuerpo, x, y, C(c))
      elseif m <= L * 0.15 and a < 0 and a > -L * 1.05 + m then
        px(fuego, x, y, C(m < L * 0.06 and a > -L * 0.75 and "fff0a0" or "ff8a2a"))
      end
    end
  end
  for y = 0, t - 1 do for x = 0, t - 1 do if lleno(fuego, x, y) then px(g, x, y, fuego:getPixel(x, y)) end end end
  for y = 0, t - 1 do
    for x = 0, t - 1 do
      if lleno(cuerpo, x, y) then px(g, x, y, cuerpo:getPixel(x, y))
      elseif lleno(cuerpo, x - 1, y) or lleno(cuerpo, x + 1, y) or lleno(cuerpo, x, y - 1) or lleno(cuerpo, x, y + 1) then
        px(g, x, y, C("ffffff"))
      end
    end
  end
end

local maestros = {}
for _, t in ipairs({ 16, 24, 32 }) do
  local ruta = app.fs.joinPath(DIR, "icono_" .. t .. ".aseprite")
  if not app.fs.isFile(ruta) then
    local s = Sprite(t, t, ColorMode.RGB)
    s.layers[1].name = "ventana"
    local capa = s:newLayer()
    capa.name = "nave"
    local a, b = Image(t, t, ColorMode.RGB), Image(t, t, ColorMode.RGB)
    ventana(a, t, DISENIO[t])
    nave(b, t, DISENIO[t])
    s:newCel(s.layers[1], 1, a, Point(0, 0))
    s:newCel(capa, 1, b, Point(0, 0))
    s:saveAs(ruta)
    s:close()
  end
  local s = app.open(ruta)
  local img = Image(t, t, ColorMode.RGB)
  img:drawSprite(s, 1)
  maestros[t] = img
  s:close()
end

-- image.ico: cada tamaño es un maestro agrandado un número entero de veces
local entradas = {}
for _, q in ipairs({ { 256, 32 }, { 128, 32 }, { 64, 32 }, { 48, 24 }, { 32, 32 }, { 24, 24 }, { 16, 16 } }) do
  local t, m = q[1], maestros[q[2]]
  local e = t // q[2]
  local color, mascara = {}, {}
  for y = t - 1, 0, -1 do
    local bits, fila = {}, {}
    for x = 0, t - 1 do
      local c = m:getPixel(x // e, y // e)
      fila[#fila + 1] = string.char(pc.rgbaB(c), pc.rgbaG(c), pc.rgbaR(c), pc.rgbaA(c))
      bits[x // 8 + 1] = (bits[x // 8 + 1] or 0) | (pc.rgbaA(c) == 0 and (128 >> (x % 8)) or 0)
    end
    while #bits % 4 ~= 0 do bits[#bits + 1] = 0 end
    color[#color + 1] = table.concat(fila)
    mascara[#mascara + 1] = string.char(table.unpack(bits))
  end
  local datos = table.concat(color) .. table.concat(mascara)
  entradas[#entradas + 1] = { t, string.pack("<I4i4i4I2I2I4I4i4i4I4I4", 40, t, t * 2, 1, 32, 0, #datos, 0, 0, 0, 0) .. datos }
end
local f = io.open(app.fs.joinPath(RAIZ, "image.ico"), "wb")
f:write(string.pack("<I2I2I2", 0, 1, #entradas))
local pos = 6 + 16 * #entradas
for _, q in ipairs(entradas) do
  f:write(string.pack("<BBBBI2I2I4I4", q[1] % 256, q[1] % 256, 0, 0, 1, 32, #q[2], pos))
  pos = pos + #q[2]
end
for _, q in ipairs(entradas) do f:write(q[2]) end
f:close()
print("image.ico listo")
