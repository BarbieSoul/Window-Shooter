-- Convierte cada arte/*.aseprite en una tira de PNG dentro de sprites/.
-- El nombre termina en la cantidad de cuadros: jugador_4f.png tiene 4.
-- Corré esto cada vez que edites un sprite a mano en Aseprite:
--   Aseprite.exe -b --script arte/exportar.lua   (desde la carpeta del proyecto)

local ARTE = app.fs.joinPath(app.fs.currentPath, "arte")
local SALIDA = app.fs.joinPath(app.fs.currentPath, "sprites")
app.fs.makeDirectory(SALIDA)
-- Borra las tiras viejas, por si cambió la cantidad de cuadros
for _, f in ipairs(app.fs.listFiles(SALIDA)) do
  if f:match("_%d+f%.png$") then os.remove(app.fs.joinPath(SALIDA, f)) end
end

local total = 0
for _, f in ipairs(app.fs.listFiles(ARTE)) do
  if app.fs.fileExtension(f) == "aseprite" then
    local s = app.open(app.fs.joinPath(ARTE, f))
    local n = #s.frames
    local tira = Image(s.width * n, s.height, ColorMode.RGB)
    for i = 1, n do tira:drawSprite(s, i, Point((i - 1) * s.width, 0)) end
    tira:saveAs(app.fs.joinPath(SALIDA, string.format("%s_%df.png", app.fs.fileTitle(f), n)))
    s:close()
    total = total + 1
  end
end
print(total .. " sprites exportados")
