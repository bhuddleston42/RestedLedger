local lib=LibStub:NewLibrary("LibQTip-1.0",9999)
function lib:Acquire(_,cols,...)
 assert(cols==6 and select("#",...)==6)
 local t={lines={},scripts={},height=200,width=500,scrollFrame={SetPoint=function() end}}
 function t:Clear() self.lines={};self.scripts={} end
 function t:AddLine(...) self.lines[#self.lines+1]={...};return #self.lines end
 t.AddHeader=t.AddLine
 function t:AddSeparator() return self:AddLine() end
 function t:SetCell(line,col,text,justify,span) assert(self.lines[line] and col==1 and justify=="LEFT" and span==6);self.lines[line][col]=text end
 function t:SetLineScript(line,event,fn,arg) self.scripts[line]=self.scripts[line] or {};self.scripts[line][event]={fn,arg} end
 function t:GetScale() return 1 end
 function t:GetTop() if self.anchor and self.visible and not Mock.noGeometry then return 800 end end
 function t:GetBottom() if self.anchor and self.visible and not Mock.noGeometry then return 600 end end
 function t:SetClampedToScreen() end
 function t:SetHeight(h) self.outerHeight=h end
 function t:SetWidth(w) self.outerWidth=w end
 function t:UpdateScrolling(h) assert(h>0);Mock.scrollCalls=(Mock.scrollCalls or 0)+1;return Mock.realScrolling(self,h) end
 function t:Show() self.visible=true end
 function t:SmartAnchorTo(a) assert(a);self.anchor=a end
 function t:SetAutoHideDelay(delay,a,release) self.delay=delay;self.release=release end
 Mock.tip=t;return t
end
function lib:Release(t) t.visible=false;Mock.releases=(Mock.releases or 0)+1 end
