dofile('tests/mock.lua')
for line in io.lines('ForeverRested_LDB.toc') do
 if line:match('%.lua$') then
  local file=line:gsub('\\','/')
  if file:find('LibQTip-1.0.lua',1,true) then
   dofile('tests/qtip-mock.lua')
   local f=assert(io.open(file,'r'));local source=f:read('*a');f:close()
   local start=assert(source:find('function tipPrototype:UpdateScrolling(maxheight)',1,true))
   local finish=assert(source:find('\nend',start,true))+3
   assert(loadstring('local tipPrototype={} local FixCellSizes=function() end local layoutCleaner={registry={}} local TOOLTIP_PADDING=10\n'..source:sub(start,finish)..'\nMock.realScrolling=tipPrototype.UpdateScrolling'))()
  else assert(loadfile(file))('ForeverRested_LDB',TestAddon) end
 end
end
dofile('tests/test.lua')
print(TestChecks..' rested projection and broker checks passed')
