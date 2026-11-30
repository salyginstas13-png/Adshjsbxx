repeat task.wait() until game:IsLoaded()

local env=(type(getgenv)=="function" and getgenv()) or _G
if env and type(env.ProHubUnload)=="function" then
	pcall(env.ProHubUnload)
end

local Players=game:GetService("Players")
local RunService=game:GetService("RunService")
local Lighting=game:GetService("Lighting")
local MarketplaceService=game:GetService("MarketplaceService")
local HttpService=game:GetService("HttpService")
local UserInputService=game:GetService("UserInputService")
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local SoundService=game:GetService("SoundService")
local Stats=game:GetService("Stats")
local CoreGui=game:GetService("CoreGui")

repeat task.wait() until Players.LocalPlayer
local LocalPlayer=Players.LocalPlayer

pcall(function() RunService:UnbindFromRenderStep("ProHub_ThirdPersonCam") end)

local function safeHttpGet(url)
	local ok,res=pcall(function() return game:HttpGet(url) end)
	if ok and type(res)=="string" and #res>50 then return res end
	local req=(type(request)=="function" and request) or (type(http_request)=="function" and http_request) or (syn and syn.request)
	if req then
		local ok2,r=pcall(req,{Url=url,Method="GET"})
		if ok2 and type(r)=="table" and type(r.Body)=="string" then return r.Body end
	end
	return nil
end

local WindUI=(env and type(env.ProHub_WindUI)=="table") and env.ProHub_WindUI or nil
if not WindUI then
	for _,u in ipairs({
		"https://github.com/Footagesus/WindUI/releases/latest/download/main.lua",
		"https://raw.githubusercontent.com/Footagesus/WindUI/main/dist/main.lua",
		"https://cdn.jsdelivr.net/gh/Footagesus/WindUI@main/dist/main.lua"
	}) do
		local body=safeHttpGet(u)
		if body and #body>5000 and not body:find("404: Not Found") then
			local fn=loadstring(body)
			if fn then
				local okRun,lib=pcall(fn)
				if okRun and type(lib)=="table" then
					WindUI=lib
					if env then env.ProHub_WindUI=lib end
					break
				end
			end
		end
	end
end
if not WindUI then return end

local DEFAULT_THEME_COLOR=Color3.fromRGB(255,255,255)
local InitialClockTime=Lighting.ClockTime
local OrigCam={Mode=LocalPlayer.CameraMode,MinZoom=LocalPlayer.CameraMinZoomDistance,MaxZoom=LocalPlayer.CameraMaxZoomDistance}

local State={
	SilentAim=false,SilentMode="Head",HitChance=100,ShowCircle=false,CircleRadius=90,NoRecoil=false,
	EspEnabled=false,EspColor=Color3.fromRGB(255,255,255),
	ShowRealCrosshair=false,CrosshairColor=Color3.fromRGB(255,45,45),CrosshairSize=13,CrosshairSpeed=8,CrosshairThickness=3,
	TargetHud=false,PinTargetHud=false,TimeOfDay=math.clamp(math.floor(InitialClockTime+0.5),0,24),
	SelfChams=false,SelfChamsStyle="ForceField",SelfChamsColor=Color3.fromRGB(185,120,255),
	HandChams=false,HandChamsStyle="ForceField",HandChamsColor=Color3.fromRGB(185,120,255),
	GunChams=false,GunChamsStyle="ForceField",GunChamsColor=Color3.fromRGB(185,120,255),
	FpsBoost=false,PingOpt=false,Spinbot=false,SpinSpeed=50,SpeedEnabled=false,ThirdPerson=false,
	SoundsType="Hitsound",Hitsounds=false,HitsoundType="Neverlose",SoundVolume=3,
	ThemeColor=DEFAULT_THEME_COLOR,Language="Русский"
}

local Unloaded,isLoadingConfig,timeChangedByUser,InfiniteYieldInjected=false,false,false,false
local Connections,Threads={},{}
local function trackConn(c) if c then table.insert(Connections,c) end return c end
local function trackThread(fn) local t=task.spawn(fn) table.insert(Threads,t) return t end

local Languages={
	["Русский"]={
		Main="Main",Combat="Combat",Visuals="Visuals",Misc="Misc",Settings="Settings",
		PlayerInfo="Player Info",PlaceInfo="Place Info",FpsPingInfo="Fps & Ping Info",ScriptInfo="Script Info",
		Nick="Ник",Age="Возраст аккаунта",Days="дн.",Injector="Инжектор",
		PlaceName="Плейс",PlaceOnline="Онлайн плейса",ServerOnline="Онлайн сервера",
		FpsLabel="FPS",PingLabel="Пинг",Ms="мс",
		Release="Релиз: 1 декабря",Stealer="Нет стиллера",Status="Статус: Работает",
		SilentAim="Silent Aim",SilentMode="Silent Aim Mode",HitChance="Hit Chance",
		ShowCircle="Show Silent Aim Circle",CircleSize="Размер круга",NoRecoil="No Recoil",
		ESP="ESP",EspColor="ESP Color",
		ShowRealCrosshair="Show My Real Crosshair",CrosshairColor="Color Real Crosshair",
		CrosshairSize="Размер прицела",CrosshairSpeed="Скорость вращения",CrosshairThickness="Жирность прицела",
		TargetHud="Target Hud",PinTargetHud="Pin Target Hud",TimeOfDay="Время суток",
		SelfChams="Self Chams",SelfChamsStyle="Self Chams Style",SelfChamsColor="Self Chams Color",
		HandChams="Hand Chams",HandChamsStyle="Hand Chams Style",HandChamsColor="Hand Chams Color",
		GunChams="Gun Chams",GunChamsStyle="Gun Chams Style",GunChamsColor="Gun Chams Color",
		FpsBoost="Fps Boost",PingOpt="Ping Optimization",
		Spinbot="Spinbot",SpinSpeed="Spinbot Speed",InfiniteYield="Infinite Yield",Speed="Speed",ThirdPerson="Third Person",
		SoundsType="Sounds Type",HitsoundType="Выбор звука",SoundVolume="Громкость звуков",
		LangTitle="Язык / Language",ConfigName="Название конфига",
		SelectConfig="Выбор конфига",SaveCfg="Сохранить конфиг",LoadCfg="Загрузить конфиг",
		DeleteCfg="Удалить конфиг",ThemeColor="Theme Color",Unload="Unload Script",
		IYOnce="Infinite Yield уже заинжекчен",IYDone="Infinite Yield успешно заинжекчен"
	},
	["English"]={
		Main="Main",Combat="Combat",Visuals="Visuals",Misc="Misc",Settings="Settings",
		PlayerInfo="Player Info",PlaceInfo="Place Info",FpsPingInfo="Fps & Ping Info",ScriptInfo="Script Info",
		Nick="Nickname",Age="Account Age",Days="days",Injector="Executor",
		PlaceName="Place",PlaceOnline="Place Online",ServerOnline="Server Online",
		FpsLabel="FPS",PingLabel="Ping",Ms="ms",
		Release="Release: December 1",Stealer="No Stealer",Status="Status: Working",
		SilentAim="Silent Aim",SilentMode="Silent Aim Mode",HitChance="Hit Chance",
		ShowCircle="Show Silent Aim Circle",CircleSize="Circle Size",NoRecoil="No Recoil",
		ESP="ESP",EspColor="ESP Color",
		ShowRealCrosshair="Show My Real Crosshair",CrosshairColor="Color Real Crosshair",
		CrosshairSize="Crosshair Size",CrosshairSpeed="Rotation Speed",CrosshairThickness="Crosshair Thickness",
		TargetHud="Target Hud",PinTargetHud="Pin Target Hud",TimeOfDay="Time of Day",
		SelfChams="Self Chams",SelfChamsStyle="Self Chams Style",SelfChamsColor="Self Chams Color",
		HandChams="Hand Chams",HandChamsStyle="Hand Chams Style",HandChamsColor="Hand Chams Color",
		GunChams="Gun Chams",GunChamsStyle="Gun Chams Style",GunChamsColor="Gun Chams Color",
		FpsBoost="Fps Boost",PingOpt="Ping Optimization",
		Spinbot="Spinbot",SpinSpeed="Spinbot Speed",InfiniteYield="Infinite Yield",Speed="Speed",ThirdPerson="Third Person",
		SoundsType="Sounds Type",HitsoundType="Sound Type",SoundVolume="Sound Volume",
		LangTitle="Language",ConfigName="Config Name",
		SelectConfig="Select Config",SaveCfg="Save Config",LoadCfg="Load Config",
		DeleteCfg="Delete Config",ThemeColor="Theme Color",Unload="Unload Script",
		IYOnce="Infinite Yield is already injected",IYDone="Infinite Yield injected"
	},
	["العربية"]={
		Main="Main",Combat="Combat",Visuals="Visuals",Misc="Misc",Settings="Settings",
		PlayerInfo="Player Info",PlaceInfo="Place Info",FpsPingInfo="Fps & Ping Info",ScriptInfo="Script Info",
		Nick="الاسم",Age="عمر الحساب",Days="يوم",Injector="الحاقن",
		PlaceName="الماب",PlaceOnline="المتصلون بالماب",ServerOnline="متصلو السيرفر",
		FpsLabel="FPS",PingLabel="البنق",Ms="ms",
		Release="الإصدار: 1 ديسمبر",Stealer="بدون ستيلر",Status="الحالة: يعمل",
		SilentAim="Silent Aim",SilentMode="Silent Aim Mode",HitChance="Hit Chance",
		ShowCircle="Show Silent Aim Circle",CircleSize="حجم الدائرة",NoRecoil="No Recoil",
		ESP="ESP",EspColor="ESP Color",
		ShowRealCrosshair="Show My Real Crosshair",CrosshairColor="Color Real Crosshair",
		CrosshairSize="حجم المؤشر",CrosshairSpeed="سرعة الدوران",CrosshairThickness="سمك المؤشر",
		TargetHud="Target Hud",PinTargetHud="Pin Target Hud",TimeOfDay="وقت اليوم",
		SelfChams="Self Chams",SelfChamsStyle="Self Chams Style",SelfChamsColor="Self Chams Color",
		HandChams="Hand Chams",HandChamsStyle="Hand Chams Style",HandChamsColor="Hand Chams Color",
		GunChams="Gun Chams",GunChamsStyle="Gun Chams Style",GunChamsColor="Gun Chams Color",
		FpsBoost="Fps Boost",PingOpt="Ping Optimization",
		Spinbot="Spinbot",SpinSpeed="Spinbot Speed",InfiniteYield="Infinite Yield",Speed="Speed",ThirdPerson="Third Person",
		SoundsType="Sounds Type",HitsoundType="نوع الصوت",SoundVolume="مستوى الصوت",
		LangTitle="اللغة / Language",ConfigName="اسم الكونفق",
		SelectConfig="اختر الكونفق",SaveCfg="حفظ الكونفق",LoadCfg="تحميل الكونفق",
		DeleteCfg="حذف الكونفق",ThemeColor="Theme Color",Unload="Unload Script",
		IYOnce="تم حقن Infinite Yield مسبقاً",IYDone="تم حقن Infinite Yield"
	},
	["中文"]={
		Main="Main",Combat="Combat",Visuals="Visuals",Misc="Misc",Settings="Settings",
		PlayerInfo="Player Info",PlaceInfo="Place Info",FpsPingInfo="Fps & Ping Info",ScriptInfo="Script Info",
		Nick="昵称",Age="账号天数",Days="天",Injector="注入器",
		PlaceName="游戏名称",PlaceOnline="游戏在线",ServerOnline="服务器在线",
		FpsLabel="FPS",PingLabel="延迟",Ms="ms",
		Release="发布日期: 12月1日",Stealer="无盗号木马",Status="状态: 正常运行",
		SilentAim="Silent Aim",SilentMode="Silent Aim Mode",HitChance="Hit Chance",
		ShowCircle="Show Silent Aim Circle",CircleSize="圆圈大小",NoRecoil="No Recoil",
		ESP="ESP",EspColor="ESP Color",
		ShowRealCrosshair="Show My Real Crosshair",CrosshairColor="Color Real Crosshair",
		CrosshairSize="准星大小",CrosshairSpeed="旋转速度",CrosshairThickness="准星粗细",
		TargetHud="Target Hud",PinTargetHud="Pin Target Hud",TimeOfDay="时间调节",
		SelfChams="Self Chams",SelfChamsStyle="Self Chams Style",SelfChamsColor="Self Chams Color",
		HandChams="Hand Chams",HandChamsStyle="Hand Chams Style",HandChamsColor="Hand Chams Color",
		GunChams="Gun Chams",GunChamsStyle="Gun Chams Style",GunChamsColor="Gun Chams Color",
		FpsBoost="Fps Boost",PingOpt="Ping Optimization",
		Spinbot="Spinbot",SpinSpeed="Spinbot Speed",InfiniteYield="Infinite Yield",Speed="Speed",ThirdPerson="Third Person",
		SoundsType="Sounds Type",HitsoundType="音效选择",SoundVolume="音效音量",
		LangTitle="语言 / Language",ConfigName="配置名称",
		SelectConfig="选择配置",SaveCfg="保存配置",LoadCfg="加载配置",
		DeleteCfg="删除配置",ThemeColor="Theme Color",Unload="Unload Script",
		IYOnce="Infinite Yield 已经注入过了",IYDone="Infinite Yield 注入成功"
	},
	["한국어"]={
		Main="Main",Combat="Combat",Visuals="Visuals",Misc="Misc",Settings="Settings",
		PlayerInfo="Player Info",PlaceInfo="Place Info",FpsPingInfo="Fps & Ping Info",ScriptInfo="Script Info",
		Nick="닉네임",Age="계정 일수",Days="일",Injector="인젝터",
		PlaceName="플레이스",PlaceOnline="전체 동접",ServerOnline="서버 인원",
		FpsLabel="FPS",PingLabel="핑",Ms="ms",
		Release="출시: 12월 1일",Stealer="스틸러 없음",Status="상태: 작동 중",
		SilentAim="Silent Aim",SilentMode="Silent Aim Mode",HitChance="Hit Chance",
		ShowCircle="Show Silent Aim Circle",CircleSize="원 크기",NoRecoil="No Recoil",
		ESP="ESP",EspColor="ESP Color",
		ShowRealCrosshair="Show My Real Crosshair",CrosshairColor="Color Real Crosshair",
		CrosshairSize="조준선 크기",CrosshairSpeed="회전 속도",CrosshairThickness="조준선 굵기",
		TargetHud="Target Hud",PinTargetHud="Pin Target Hud",TimeOfDay="시간 조절",
		SelfChams="Self Chams",SelfChamsStyle="Self Chams Style",SelfChamsColor="Self Chams Color",
		HandChams="Hand Chams",HandChamsStyle="Hand Chams Style",HandChamsColor="Hand Chams Color",
		GunChams="Gun Chams",GunChamsStyle="Gun Chams Style",GunChamsColor="Gun Chams Color",
		FpsBoost="Fps Boost",PingOpt="Ping Optimization",
		Spinbot="Spinbot",SpinSpeed="Spinbot Speed",InfiniteYield="Infinite Yield",Speed="Speed",ThirdPerson="Third Person",
		SoundsType="Sounds Type",HitsoundType="사운드 선택",SoundVolume="사운드 볼륨",
		LangTitle="언어 / Language",ConfigName="컨피그 이름",
		SelectConfig="컨피그 선택",SaveCfg="컨피그 저장",LoadCfg="컨피그 불러오기",
		DeleteCfg="컨피그 삭제",ThemeColor="Theme Color",Unload="Unload Script",
		IYOnce="Infinite Yield가 이미 인젝션되었습니다",IYDone="Infinite Yield 인젝션 완료"
	}
}

local function L(key)
	local pack=Languages[State.Language] or Languages["Русский"]
	return pack[key] or Languages["English"][key] or key
end

local function isDefaultWhite(col) return col.R>0.94 and col.G>0.94 and col.B>0.94 end
local function colorsEqual(a,b) return a and b and math.abs(a.R-b.R)<0.01 and math.abs(a.G-b.G)<0.01 and math.abs(a.B-b.B)<0.01 end
local guiParent=(type(gethui)=="function" and select(2,pcall(gethui))) or CoreGui

local function styleOpenPillButton()
	pcall(function()
		for _,gui in ipairs(guiParent:GetChildren()) do
			if gui:IsA("ScreenGui") and gui.Name:lower():find("windui") then
				for _,obj in ipairs(gui:GetDescendants()) do
					if obj:IsA("TextLabel") and obj.Text=="ProHub" then
						local pill=obj.Parent
						while pill and pill~=gui do
							if (pill:IsA("Frame") or pill:IsA("TextButton") or pill:IsA("ImageButton") or pill:IsA("CanvasGroup"))
								and pill.AbsoluteSize.Y>18 and pill.AbsoluteSize.Y<=56
								and pill.AbsoluteSize.X>60 and pill.AbsoluteSize.X<=260 then
								if pill.BackgroundTransparency<0.95 then
									pill.BackgroundColor3=Color3.fromRGB(14,14,17)
									pill.BackgroundTransparency=0.06
								end
								local corner=pill:FindFirstChildOfClass("UICorner") or Instance.new("UICorner",pill)
								corner.CornerRadius=UDim.new(1,0)
								local st=pill:FindFirstChildOfClass("UIStroke")
								if st then
									st.Color=isDefaultWhite(State.ThemeColor) and Color3.fromRGB(58,58,68) or State.ThemeColor
									st.Thickness=1.3
								end
								for _,sub in ipairs(pill:GetDescendants()) do
									if sub:IsA("UICorner") then sub.CornerRadius=UDim.new(1,0)
									elseif (sub:IsA("Frame") or sub:IsA("TextButton") or sub:IsA("ImageButton") or sub:IsA("CanvasGroup"))
										and sub.BackgroundTransparency<0.95 and sub.Name~="Divider" and sub.AbsoluteSize.X>10 then
										sub.BackgroundColor3=Color3.fromRGB(14,14,17)
									elseif sub:IsA("ImageLabel") then sub.ImageColor3=State.ThemeColor end
								end
							end
							pill=pill.Parent
						end
					end
				end
			end
		end
	end)
end

local isApplyingTheme=false
local function applyWindTheme(accentCol)
	if isApplyingTheme then return end
	isApplyingTheme=true
	State.ThemeColor=accentCol
	local outlineCol=isDefaultWhite(accentCol) and Color3.fromRGB(58,58,68) or accentCol
	pcall(function()
		WindUI:AddTheme({
			Name="ProHubDark",Accent=accentCol,Dialog=Color3.fromRGB(20,20,24),Outline=outlineCol,
			Text=Color3.fromRGB(245,245,248),Placeholder=Color3.fromRGB(145,145,155),
			Background=Color3.fromRGB(14,14,17),Button=Color3.fromRGB(32,32,38),Icon=accentCol
		})
		WindUI:SetTheme("ProHubDark")
	end)
	styleOpenPillButton()
	isApplyingTheme=false
end

applyWindTheme(State.ThemeColor)

local Window=WindUI:CreateWindow({
	Title="ProHub",Icon="zap",Author="ProHub",Folder="ProHub",
	Size=UDim2.fromOffset(600,420),Transparent=true,Theme="ProHubDark",
	SideBarWidth=165,HideSearchBar=true,ScrollBarEnabled=true
})

pcall(function()
	Window:EditOpenButton({
		Title="ProHub",Icon="zap",CornerRadius=UDim.new(1,0),StrokeThickness=1.3,
		Color=ColorSequence.new(Color3.fromRGB(14,14,17),Color3.fromRGB(14,14,17)),
		OnlyMobile=false,Enabled=true,Draggable=true
	})
end)

trackThread(function()
	for _=1,8 do styleOpenPillButton() task.wait(0.25) end
end)

local ExecutorName="Unknown"
pcall(function()
	if type(identifyexecutor)=="function" then ExecutorName=tostring(identifyexecutor())
	elseif type(getexecutorname)=="function" then ExecutorName=tostring(getexecutorname()) end
end)

local PlaceNameText,PlaceOnlineText=game.Name,"..."
trackThread(function()
	local ok,info=pcall(function() return MarketplaceService:GetProductInfo(game.PlaceId) end)
	if ok and type(info)=="table" and info.Name then PlaceNameText=tostring(info.Name) end
	local body=safeHttpGet("https://games.roblox.com/v1/games?universeIds="..tostring(game.GameId))
	if body then
		local okJ,dec=pcall(function() return HttpService:JSONDecode(body) end)
		if okJ and type(dec)=="table" and type(dec.data)=="table" and dec.data[1] and dec.data[1].playing then
			PlaceOnlineText=tostring(dec.data[1].playing)
			return
		end
	end
	PlaceOnlineText=tostring(#Players:GetPlayers())
end)

local TabMain=Window:Tab({Title=L("Main"),Icon="house"})
local TabCombat=Window:Tab({Title=L("Combat"),Icon="crosshair"})
local TabVisuals=Window:Tab({Title=L("Visuals"),Icon="eye"})
local TabMisc=Window:Tab({Title=L("Misc"),Icon="wrench"})
local TabSettings=Window:Tab({Title=L("Settings"),Icon="settings"})

local PlayerInfoPara=TabMain:Paragraph({Title=L("PlayerInfo"),Desc=""})
local PlaceInfoPara=TabMain:Paragraph({Title=L("PlaceInfo"),Desc=""})
local FpsPingPara=TabMain:Paragraph({Title=L("FpsPingInfo"),Desc=""})
local ScriptInfoPara=TabMain:Paragraph({Title=L("ScriptInfo"),Desc=""})

local currentFps,frameCounter,lastFpsClock=60,0,tick()
local function getPingMs()
	local ok,val=pcall(function() return math.floor(Stats.Network.ServerStatsItem["Data Ping"]:GetValue()+0.5) end)
	if ok and type(val)=="number" and val>0 then return val end
	local ok2,val2=pcall(function() return math.floor(LocalPlayer:GetNetworkPing()*1000+0.5) end)
	if ok2 and type(val2)=="number" and val2>=0 then return val2 end
	return 0
end

local function updateMainParagraphs()
	local srvOnline=tostring(#Players:GetPlayers()).." / "..tostring(Players.MaxPlayers)
	local pingVal=getPingMs()
	pcall(function()
		PlayerInfoPara:SetTitle(L("PlayerInfo"))
		PlayerInfoPara:SetDesc(L("Nick")..": "..LocalPlayer.Name.."\n"..L("Age")..": "..tostring(LocalPlayer.AccountAge).." "..L("Days").."\n"..L("Injector")..": "..ExecutorName)
		PlaceInfoPara:SetTitle(L("PlaceInfo"))
		PlaceInfoPara:SetDesc(L("PlaceName")..": "..PlaceNameText.."\n"..L("PlaceOnline")..": "..PlaceOnlineText.."\n"..L("ServerOnline")..": "..srvOnline)
		FpsPingPara:SetTitle(L("FpsPingInfo"))
		FpsPingPara:SetDesc(L("FpsLabel")..": "..tostring(currentFps).."\n"..L("PingLabel")..": "..tostring(pingVal).." "..L("Ms"))
		ScriptInfoPara:SetTitle(L("ScriptInfo"))
		ScriptInfoPara:SetDesc(L("Release").."\n"..L("Stealer").."\n"..L("Status"))
	end)
end

updateMainParagraphs()
trackThread(function()
	while not Unloaded do updateMainParagraphs() task.wait(0.6) end
end)

-- Third Person (overrides Rivals first-person lock & restores body visibility)
local ThirdPersonRP=RaycastParams.new()
ThirdPersonRP.FilterType=Enum.RaycastFilterType.Exclude
ThirdPersonRP.IgnoreWater=true

local function restoreCharVisibility()
	local ch=LocalPlayer.Character
	if not ch then return end
	for _,d in ipairs(ch:GetDescendants()) do
		if (d:IsA("BasePart") or d:IsA("Decal")) and d.Name~="HumanoidRootPart" then
			d.LocalTransparencyModifier=0
		end
	end
end

local function applyThirdPerson(enabled)
	State.ThirdPerson=enabled
	pcall(function()
		if enabled then
			LocalPlayer.CameraMode=Enum.CameraMode.Classic
			LocalPlayer.CameraMinZoomDistance=0.5
			LocalPlayer.CameraMaxZoomDistance=24
			restoreCharVisibility()
		else
			LocalPlayer.CameraMode=OrigCam.Mode
			LocalPlayer.CameraMinZoomDistance=OrigCam.MinZoom
			LocalPlayer.CameraMaxZoomDistance=OrigCam.MaxZoom
		end
	end)
end

RunService:BindToRenderStep("ProHub_ThirdPersonCam",Enum.RenderPriority.Camera.Value+1,function()
	if Unloaded or not State.ThirdPerson then return end
	local cam=workspace.CurrentCamera
	local ch=LocalPlayer.Character
	local head=ch and ch:FindFirstChild("Head")
	local hrp=ch and ch:FindFirstChild("HumanoidRootPart")
	if not cam or not ch or not (head or hrp) then return end
	if LocalPlayer.CameraMode~=Enum.CameraMode.Classic then LocalPlayer.CameraMode=Enum.CameraMode.Classic end
	restoreCharVisibility()
	local pivotPos=head and head.Position or (hrp.Position+Vector3.new(0,1.5,0))
	local rot=cam.CFrame-cam.CFrame.Position
	local desiredOffset=rot*Vector3.new(0,0.65,11)
	ThirdPersonRP.FilterDescendantsInstances={ch,cam}
	local hit=workspace:Raycast(pivotPos,desiredOffset,ThirdPersonRP)
	local finalPos=hit and (hit.Position-desiredOffset.Unit*0.4) or (pivotPos+desiredOffset)
	cam.CFrame=CFrame.new(finalPos)*rot
end)

-- Self Chams, Hand Chams, Gun Chams
local OrigPartProps=setmetatable({},{__mode="k"})
local function styleToMat(st)
	if st=="Neon" then return Enum.Material.Neon,0.12
	elseif st=="Glass" then return Enum.Material.Glass,0.35
	elseif st=="Ghost" then return Enum.Material.ForceField,0.58
	else return Enum.Material.ForceField,0.2 end
end

local function applyPartCham(part,mat,transp,col)
	if not OrigPartProps[part] then
		OrigPartProps[part]={Material=part.Material,Color=part.Color,Transparency=part.Transparency}
	end
	part.Material=mat
	part.Color=col
	if part.Name~="HumanoidRootPart" and OrigPartProps[part].Transparency<0.95 then
		part.Transparency=transp
	end
end

local function revertPartCham(part)
	local orig=OrigPartProps[part]
	if orig and part and part.Parent then
		part.Material=orig.Material
		part.Color=orig.Color
		part.Transparency=orig.Transparency
		OrigPartProps[part]=nil
	end
end

local function isHandPartName(n)
	n=n:lower()
	return n:find("arm") or n:find("hand") or n:find("glove") or n:find("sleeve") or n:find("wrist") or n:find("finger")
end

local function updateAllChams()
	local ch=LocalPlayer.Character
	local cam=workspace.CurrentCamera
	local touched=setmetatable({},{__mode="k"})

	if ch then
		for _,obj in ipairs(ch:GetDescendants()) do
			if obj:IsA("BasePart") and obj.Name~="HumanoidRootPart" and obj.Transparency<0.98 then
				local inTool=obj:FindFirstAncestorOfClass("Tool")~=nil
				local inWeapon=false
				local p=obj.Parent
				while p and p~=ch do
					if p:IsA("Model") and not p:FindFirstChildOfClass("Humanoid") and (p:FindFirstChild("Handle") or p:FindFirstChild("Muzzle") or p:FindFirstChild("Barrel") or p.Name:lower():find("gun") or p.Name:lower():find("weapon") or p.Name:lower():find("knife")) then
						inWeapon=true
						break
					end
					p=p.Parent
				end
				if inTool or inWeapon then
					if State.GunChams then
						local mat,tr=styleToMat(State.GunChamsStyle)
						applyPartCham(obj,mat,tr,State.GunChamsColor)
						touched[obj]=true
					end
				elseif isHandPartName(obj.Name) and State.HandChams then
					local mat,tr=styleToMat(State.HandChamsStyle)
					applyPartCham(obj,mat,tr,State.HandChamsColor)
					obj.LocalTransparencyModifier=0
					touched[obj]=true
				elseif State.SelfChams then
					local mat,tr=styleToMat(State.SelfChamsStyle)
					applyPartCham(obj,mat,tr,State.SelfChamsColor)
					obj.LocalTransparencyModifier=0
					touched[obj]=true
				end
			end
		end
	end

	if cam and (State.HandChams or State.GunChams) then
		for _,obj in ipairs(cam:GetDescendants()) do
			if obj:IsA("BasePart") and obj.Transparency<0.98 then
				local isArm=isHandPartName(obj.Name) or (obj.Parent and isHandPartName(obj.Parent.Name))
				if isArm then
					if State.HandChams then
						local mat,tr=styleToMat(State.HandChamsStyle)
						applyPartCham(obj,mat,tr,State.HandChamsColor)
						touched[obj]=true
					end
				elseif State.GunChams then
					local mat,tr=styleToMat(State.GunChamsStyle)
					applyPartCham(obj,mat,tr,State.GunChamsColor)
					touched[obj]=true
				end
			end
		end
	end

	for part,_ in pairs(OrigPartProps) do
		if not touched[part] then revertPartCham(part) end
	end
end

-- Silent Aim Circle GUI
if guiParent:FindFirstChild("ProHub_SilentCircleGui") then guiParent.ProHub_SilentCircleGui:Destroy() end
local CircleGui=Instance.new("ScreenGui")
CircleGui.Name="ProHub_SilentCircleGui"
CircleGui.IgnoreGuiInset=true
CircleGui.ResetOnSpawn=false
CircleGui.DisplayOrder=999999
CircleGui.Enabled=false
CircleGui.Parent=guiParent

local OuterCircle=Instance.new("Frame")
OuterCircle.AnchorPoint=Vector2.new(0.5,0.5)
OuterCircle.Position=UDim2.fromScale(0.5,0.5)
OuterCircle.Size=UDim2.fromOffset(State.CircleRadius*2,State.CircleRadius*2)
OuterCircle.BackgroundColor3=Color3.fromRGB(165,140,195)
OuterCircle.BackgroundTransparency=0.84
OuterCircle.BorderSizePixel=0
OuterCircle.Parent=CircleGui
Instance.new("UICorner",OuterCircle).CornerRadius=UDim.new(1,0)

local OuterStroke=Instance.new("UIStroke",OuterCircle)
OuterStroke.Color=Color3.fromRGB(220,210,235)
OuterStroke.Thickness=1.6
OuterStroke.Transparency=0.22

local ReticleBrackets={}
for _,deg in ipairs({0,90,180,270}) do
	local slot=Instance.new("Frame")
	slot.AnchorPoint=Vector2.new(0.5,0.5)
	slot.Position=UDim2.fromScale(0.5,0.5)
	slot.Size=UDim2.fromOffset(72,72)
	slot.Rotation=deg
	slot.BackgroundTransparency=1
	slot.Parent=OuterCircle

	local clip=Instance.new("Frame")
	clip.AnchorPoint=Vector2.new(0.5,0)
	clip.Position=UDim2.fromScale(0.5,0)
	clip.Size=UDim2.fromScale(0.52,0.22)
	clip.ClipsDescendants=true
	clip.BackgroundTransparency=1
	clip.Parent=slot

	local arc=Instance.new("Frame")
	arc.AnchorPoint=Vector2.new(0.5,0)
	arc.Position=UDim2.fromScale(0.5,0.08)
	arc.Size=UDim2.fromOffset(68,68)
	arc.BackgroundTransparency=1
	arc.Parent=clip
	Instance.new("UICorner",arc).CornerRadius=UDim.new(1,0)

	local st=Instance.new("UIStroke",arc)
	st.Color=Color3.fromRGB(225,220,235)
	st.Thickness=2.4
	st.Transparency=0.25

	table.insert(ReticleBrackets,{slot=slot,arc=arc})
end

local function updateCircleSizeVisual()
	local r=State.CircleRadius
	OuterCircle.Size=UDim2.fromOffset(r*2,r*2)
	local bDiam=math.max(36,math.floor(r*0.72))
	for _,b in ipairs(ReticleBrackets) do
		b.slot.Size=UDim2.fromOffset(bDiam,bDiam)
		b.arc.Size=UDim2.fromOffset(bDiam-4,bDiam-4)
	end
end
updateCircleSizeVisual()

-- Real Crosshair GUI
if guiParent:FindFirstChild("ProHub_RealCrosshairGui") then guiParent.ProHub_RealCrosshairGui:Destroy() end
local RealCrosshairGui=Instance.new("ScreenGui")
RealCrosshairGui.Name="ProHub_RealCrosshairGui"
RealCrosshairGui.IgnoreGuiInset=true
RealCrosshairGui.ResetOnSpawn=false
RealCrosshairGui.DisplayOrder=999998
RealCrosshairGui.Enabled=false
RealCrosshairGui.Parent=guiParent

local RealCrosshairHolder=Instance.new("Frame")
RealCrosshairHolder.AnchorPoint=Vector2.new(0.5,0.5)
RealCrosshairHolder.Position=UDim2.fromScale(0.5,0.5)
RealCrosshairHolder.Size=UDim2.fromOffset(44,44)
RealCrosshairHolder.BackgroundTransparency=1
RealCrosshairHolder.Parent=RealCrosshairGui

local CrosshairLines={}
local function makeCrosshairLine(anchor,pos)
	local line=Instance.new("Frame")
	line.AnchorPoint=anchor
	line.Position=pos
	line.BackgroundColor3=State.CrosshairColor
	line.BorderSizePixel=0
	line.Parent=RealCrosshairHolder
	Instance.new("UICorner",line).CornerRadius=UDim.new(1,0)
	local st=Instance.new("UIStroke",line)
	st.Color=Color3.fromRGB(12,12,14)
	st.Thickness=1.1
	table.insert(CrosshairLines,line)
	return line
end

local LineTop=makeCrosshairLine(Vector2.new(0.5,1),UDim2.new(0.5,0,0.5,-5))
local LineBottom=makeCrosshairLine(Vector2.new(0.5,0),UDim2.new(0.5,0,0.5,5))
local LineLeft=makeCrosshairLine(Vector2.new(1,0.5),UDim2.new(0.5,-5,0.5,0))
local LineRight=makeCrosshairLine(Vector2.new(0,0.5),UDim2.new(0.5,5,0.5,0))

local function updateRealCrosshairStyle()
	local th=State.CrosshairThickness
	local len=State.CrosshairSize
	local gap=math.max(3,math.floor(len*0.38))
	local holderSize=(len+gap)*2+10
	RealCrosshairHolder.Size=UDim2.fromOffset(holderSize,holderSize)
	LineTop.Position=UDim2.new(0.5,0,0.5,-gap)
	LineBottom.Position=UDim2.new(0.5,0,0.5,gap)
	LineLeft.Position=UDim2.new(0.5,-gap,0.5,0)
	LineRight.Position=UDim2.new(0.5,gap,0.5,0)
	LineTop.Size=UDim2.fromOffset(th,len)
	LineBottom.Size=UDim2.fromOffset(th,len)
	LineLeft.Size=UDim2.fromOffset(len,th)
	LineRight.Size=UDim2.fromOffset(len,th)
	for _,line in ipairs(CrosshairLines) do line.BackgroundColor3=State.CrosshairColor end
end
updateRealCrosshairStyle()

-- Combat & Hitsounds
local CurrentTarget,CurrentTargetPart,CurrentTargetDist=nil,nil,0
local aimbotThread,hitRollSuccess,lastHitRollClock,lastRolledTarget,lastWeaponFireClock,lastHitsoundClock=nil,true,0,nil,0,0
local directHitStamps,lastDamagedByMe={},{}

local function evaluateHitChance(forceRoll)
	if State.HitChance>=100 then hitRollSuccess=true return true end
	if State.HitChance<=0 then hitRollSuccess=false return false end
	local now=tick()
	if forceRoll or (now-lastHitRollClock)>=0.28 then
		lastHitRollClock=now
		hitRollSuccess=(math.random(1,100)<=State.HitChance)
	end
	return hitRollSuccess
end

local function isHoldingWeapon()
	local ch=LocalPlayer.Character
	if not ch then return false end
	if ch:FindFirstChildOfClass("Tool") then return true end
	for _,obj in ipairs(ch:GetChildren()) do
		if obj:IsA("Model") and (obj:FindFirstChild("Handle") or obj:FindFirstChild("Muzzle") or obj:FindFirstChild("Barrel") or obj:FindFirstChild("Tip")) then
			return true
		end
	end
	return false
end

trackConn(UserInputService.InputBegan:Connect(function(inp,gp)
	if inp.UserInputType==Enum.UserInputType.MouseButton1 or inp.UserInputType==Enum.UserInputType.Touch then
		evaluateHitChance(true)
		if not gp and isHoldingWeapon() then lastWeaponFireClock=tick() end
	end
end))

local LocalToolConns={}
local function bindLocalToolAttack(char)
	for _,cn in ipairs(LocalToolConns) do pcall(function() cn:Disconnect() end) end
	table.clear(LocalToolConns)
	if not char then return end
	local function hookTool(t)
		if t:IsA("Tool") then
			table.insert(LocalToolConns,t.Activated:Connect(function()
				lastWeaponFireClock=tick()
				evaluateHitChance(true)
			end))
		end
	end
	for _,ch in ipairs(char:GetChildren()) do hookTool(ch) end
	table.insert(LocalToolConns,char.ChildAdded:Connect(hookTool))
	if State.ThirdPerson then task.defer(applyThirdPerson,true) end
end
if LocalPlayer.Character then bindLocalToolAttack(LocalPlayer.Character) end
trackConn(LocalPlayer.CharacterAdded:Connect(bindLocalToolAttack))

local HitsoundIds={Neverlose="rbxassetid://8726881116",Skeet="rbxassetid://4817809188"}
local function playRealHitsound()
	if not State.Hitsounds or Unloaded then return end
	local now=tick()
	if (now-lastHitsoundClock)<0.055 then return end
	lastHitsoundClock=now
	local id=HitsoundIds[State.HitsoundType] or HitsoundIds.Neverlose
	pcall(function()
		local snd=Instance.new("Sound")
		snd.SoundId=id
		snd.Volume=math.clamp(tonumber(State.SoundVolume) or 3,1,10)
		snd.Parent=SoundService
		SoundService:PlayLocalSound(snd)
		task.delay(2.5,function() if snd and snd.Parent then pcall(snd.Destroy,snd) end end)
	end)
end

local function getEnemyPlayerFromInstance(inst)
	if typeof(inst)~="Instance" then return nil end
	local cur=inst
	while cur and cur~=workspace and cur~=game do
		if cur:IsA("Model") then
			local plr=Players:GetPlayerFromCharacter(cur)
			if plr and plr~=LocalPlayer then return plr end
		end
		cur=cur.Parent
	end
	return nil
end

local function scanTableForEnemyHit(tbl,depth)
	if depth>2 or type(tbl)~="table" then return end
	for k,v in pairs(tbl) do
		if typeof(v)=="Instance" then
			local plr=getEnemyPlayerFromInstance(v)
			if plr then directHitStamps[plr]=tick() lastWeaponFireClock=tick() end
		elseif type(v)=="table" then
			scanTableForEnemyHit(v,depth+1)
		elseif type(k)=="string" and (k:lower():find("hit") or k:lower():find("damage") or k:lower():find("target")) then
			lastWeaponFireClock=tick()
		end
	end
end

pcall(function()
	if type(hookmetamethod)=="function" and type(getnamecallmethod)=="function" then
		local oldNc
		oldNc=hookmetamethod(game,"__namecall",function(self,...)
			local method=getnamecallmethod()
			if not Unloaded and not checkcaller() then
				if self==workspace and (method=="Raycast" or method=="FindPartOnRay" or method=="FindPartOnRayWithIgnoreList" or method=="FindPartOnRayWithWhitelist") then
					local res=oldNc(self,...)
					if res then
						local hitInst=(typeof(res)=="RaycastResult" and res.Instance) or (typeof(res)=="Instance" and res) or nil
						local hitPlr=hitInst and getEnemyPlayerFromInstance(hitInst)
						if hitPlr then directHitStamps[hitPlr]=tick() end
					end
					return res
				elseif (method=="FireServer" or method=="InvokeServer") and typeof(self)=="Instance" then
					local rn=self.Name:lower()
					if rn:find("shoot") or rn:find("fire") or rn:find("hit") or rn:find("damage") or rn:find("attack") or rn:find("bullet") or rn:find("weapon") or rn:find("ray") then
						lastWeaponFireClock=tick()
						scanTableForEnemyHit({...},1)
					end
				end
			end
			return oldNc(self,...)
		end)
	end
end)

local hookedHitRemotes=setmetatable({},{__mode="k"})
local function hookServerHitConfirmRemote(rem)
	if not rem or not rem:IsA("RemoteEvent") or hookedHitRemotes[rem] then return end
	local n=rem.Name:lower()
	if n:find("hitmarker") or n:find("hitconfirm") or n:find("damageindicator") or n:find("showdamage") or n=="hit" or n=="damaged" then
		hookedHitRemotes[rem]=true
		trackConn(rem.OnClientEvent:Connect(function(...)
			if not State.Hitsounds or State.SoundsType~="Hitsound" or Unloaded then return end
			local args={...}
			for i=1,#args do
				local a=args[i]
				if a==LocalPlayer or a==LocalPlayer.Name or a==LocalPlayer.UserId then playRealHitsound() return end
				if typeof(a)=="Instance" then
					local plr=getEnemyPlayerFromInstance(a)
					if plr and (LocalPlayer.Team==nil or plr.Team==nil or LocalPlayer.Team~=plr.Team) then
						lastDamagedByMe[plr]=tick()
						playRealHitsound()
						return
					end
				end
			end
			if (tick()-lastWeaponFireClock)<=0.6 then playRealHitsound() end
		end))
	end
end

for _,obj in ipairs(ReplicatedStorage:GetDescendants()) do
	if obj:IsA("RemoteEvent") then hookServerHitConfirmRemote(obj) end
end
trackConn(ReplicatedStorage.DescendantAdded:Connect(function(obj)
	if obj:IsA("RemoteEvent") then hookServerHitConfirmRemote(obj) end
end))

local function didLocalPlayerDamageEnemy(plr,char,hum)
	if not plr or plr==LocalPlayer or not char or not hum then return false end
	if LocalPlayer.Team~=nil and plr.Team~=nil and LocalPlayer.Team==plr.Team then return false end
	if char:FindFirstChildOfClass("ForceField") then return false end
	local myChar=LocalPlayer.Character
	local myHum=myChar and myChar:FindFirstChildOfClass("Humanoid")
	if not myHum or myHum.Health<=0 then return false end
	local creator=hum:FindFirstChild("creator") or char:FindFirstChild("creator")
	if creator and creator:IsA("ObjectValue") and creator.Value==LocalPlayer then return true end
	local attr=hum:GetAttribute("LastDamager") or char:GetAttribute("LastDamager") or hum:GetAttribute("Attacker") or char:GetAttribute("Attacker")
	if attr~=nil and (attr==LocalPlayer.Name or attr==LocalPlayer.UserId) then return true end
	local now=tick()
	if (now-(directHitStamps[plr] or 0))<=0.45 then return true end
	if (now-lastWeaponFireClock)<=0.35 then
		if CurrentTarget==plr then return true end
		local cam=workspace.CurrentCamera
		local targetHrp=char:FindFirstChild("HumanoidRootPart")
		if cam and targetHrp then
			local toEnemy=targetHrp.Position-cam.CFrame.Position
			if toEnemy.Magnitude>0.1 and toEnemy.Magnitude<320 and cam.CFrame.LookVector:Dot(toEnemy.Unit)>=0.96 then
				return true
			end
		end
	end
	return false
end

local PlayerConns={}
local function clearPlayerConns(plr)
	if PlayerConns[plr] then
		for _,cn in ipairs(PlayerConns[plr]) do pcall(function() cn:Disconnect() end) end
		PlayerConns[plr]=nil
	end
end

local function monitorEnemyHitsound(plr,char)
	if not plr or plr==LocalPlayer or not char or Unloaded then return end
	local hum=char:FindFirstChildOfClass("Humanoid") or char:WaitForChild("Humanoid",5)
	if not hum or Unloaded then return end
	local lastHp,deathSoundPlayed=hum.Health,false
	local function handleKillSound(damagedByUs)
		if deathSoundPlayed or not State.Hitsounds or State.SoundsType~="Deadsound" then return end
		if damagedByUs or ((tick()-(lastDamagedByMe[plr] or 0))<=1.5) then
			deathSoundPlayed=true
			playRealHitsound()
		end
	end
	local c1=hum.HealthChanged:Connect(function(newHp)
		if Unloaded then return end
		if newHp<lastHp and lastHp>0 then
			local dmgUs=didLocalPlayerDamageEnemy(plr,char,hum)
			if dmgUs then lastDamagedByMe[plr]=tick() end
			if State.Hitsounds then
				if State.SoundsType=="Hitsound" and dmgUs then playRealHitsound()
				elseif State.SoundsType=="Deadsound" and newHp<=0 then handleKillSound(dmgUs) end
			end
		end
		if newHp>0 then deathSoundPlayed=false end
		lastHp=newHp
	end)
	local c2=hum.Died:Connect(function()
		if not Unloaded then handleKillSound(didLocalPlayerDamageEnemy(plr,char,hum)) end
	end)
	PlayerConns[plr]=PlayerConns[plr] or {}
	table.insert(PlayerConns[plr],c1)
	table.insert(PlayerConns[plr],c2)
end

local function setupPlayerMonitor(plr)
	if plr==LocalPlayer then return end
	clearPlayerConns(plr)
	PlayerConns[plr]={}
	if plr.Character then task.spawn(monitorEnemyHitsound,plr,plr.Character) end
	table.insert(PlayerConns[plr],plr.CharacterAdded:Connect(function(c) monitorEnemyHitsound(plr,c) end))
end

for _,plr in ipairs(Players:GetPlayers()) do setupPlayerMonitor(plr) end
trackConn(Players.PlayerAdded:Connect(setupPlayerMonitor))

local function getClosestPlayer()
	local cam=workspace.CurrentCamera
	local c=LocalPlayer.Character
	local h=c and c:FindFirstChild("HumanoidRootPart")
	if not h or not cam then return nil,nil,nil,0 end
	local vpCenter=Vector2.new(cam.ViewportSize.X*0.5,cam.ViewportSize.Y*0.5)
	local cl,cd,cp,cpart=nil,math.huge,nil,nil
	for _,p in ipairs(Players:GetPlayers()) do
		if p==LocalPlayer then continue end
		if LocalPlayer.Team~=nil and p.Team~=nil and LocalPlayer.Team==p.Team then continue end
		local oc=p.Character
		if not oc then continue end
		local hu=oc:FindFirstChildOfClass("Humanoid")
		if hu and hu.Health<=0 then continue end
		local oh=oc:FindFirstChild("HumanoidRootPart")
		local targetPart=(State.SilentMode=="Torso") and (oc:FindFirstChild("UpperTorso") or oc:FindFirstChild("Torso") or oh) or oc:FindFirstChild("Head")
		if not oh or not targetPart then continue end
		local hp,on=cam:WorldToViewportPoint(targetPart.Position)
		if not on or hp.Z<0.1 then continue end
		if (Vector2.new(hp.X,hp.Y)-vpCenter).Magnitude>State.CircleRadius then continue end
		local d=(oh.Position-h.Position).Magnitude
		if d<cd and d<300 then cd,cl,cp,cpart=d,p,targetPart.Position,targetPart end
	end
	return cl,cp,cpart,cd
end

local function aimbotLoop()
	while State.SilentAim and not Unloaded do
		local plr,tp,tpart,dist=getClosestPlayer()
		CurrentTarget,CurrentTargetPart,CurrentTargetDist=plr,tpart,dist or 0
		if plr~=lastRolledTarget then lastRolledTarget=plr evaluateHitChance(true) end
		local cam=workspace.CurrentCamera
		if tp and cam and evaluateHitChance(false) then
			cam.CFrame=CFrame.new(cam.CFrame.Position,tp)
		end
		task.wait(0.001)
	end
end

local function toggleAimbot(v)
	State.SilentAim=v
	if aimbotThread then pcall(task.cancel,aimbotThread) aimbotThread=nil end
	if v then
		evaluateHitChance(true)
		aimbotThread=trackThread(aimbotLoop)
	else
		CurrentTarget,CurrentTargetPart,CurrentTargetDist,lastRolledTarget=nil,nil,0,nil
		RealCrosshairGui.Enabled=false
	end
end

local ToggleSilentAim=TabCombat:Toggle({Title=L("SilentAim"),Value=false,Callback=toggleAimbot})
local DropSilentMode=TabCombat:Dropdown({Title=L("SilentMode"),Values={"Head","Torso"},Value="Head",Callback=function(v) State.SilentMode=v end})
local SliderHitChance=TabCombat:Slider({Title=L("HitChance"),Step=1,Value={Min=1,Max=100,Default=100},Callback=function(v) State.HitChance=math.clamp(tonumber(v) or 100,1,100) evaluateHitChance(true) end})
local ToggleShowCircle=TabCombat:Toggle({Title=L("ShowCircle"),Value=false,Callback=function(v) State.ShowCircle=v CircleGui.Enabled=v end})
local SliderCircleSize=TabCombat:Slider({Title=L("CircleSize"),Step=1,Value={Min=20,Max=400,Default=90},Callback=function(v) State.CircleRadius=math.clamp(tonumber(v) or 90,20,400) updateCircleSizeVisual() end})
local ToggleNoRecoil=TabCombat:Toggle({Title=L("NoRecoil"),Value=false,Callback=function(v) State.NoRecoil=v end})

-- ESP
local EspHighlights,EspDrawings={},{}
local function removeEspForPlayer(plr)
	if EspHighlights[plr] then pcall(function() EspHighlights[plr]:Destroy() end) EspHighlights[plr]=nil end
	local dr=EspDrawings[plr]
	if dr then
		pcall(function() if dr.Outer then dr.Outer:Remove() end if dr.Inner then dr.Inner:Remove() end end)
		EspDrawings[plr]=nil
	end
end

local function ensureEspForPlayer(plr)
	if plr==LocalPlayer then return end
	local char=plr.Character
	if not char then removeEspForPlayer(plr) return end
	local hl=EspHighlights[plr]
	if not hl or not hl.Parent or hl.Adornee~=char then
		if hl then pcall(function() hl:Destroy() end) end
		hl=Instance.new("Highlight")
		hl.Name="ProHub_ShitaroESP"
		hl.Adornee=char
		hl.FillColor=State.EspColor
		hl.FillTransparency=0.72
		hl.OutlineColor=State.EspColor
		hl.OutlineTransparency=0
		hl.DepthMode=Enum.HighlightDepthMode.AlwaysOnTop
		hl.Enabled=State.EspEnabled
		hl.Parent=char
		EspHighlights[plr]=hl
	else
		hl.FillColor=State.EspColor
		hl.OutlineColor=State.EspColor
		hl.Enabled=State.EspEnabled
	end
	if not EspDrawings[plr] then
		local ok,outer,inner=pcall(function()
			local o=Drawing.new("Square") o.Visible=false o.Filled=false o.Color=Color3.new(0,0,0) o.Thickness=4 o.ZIndex=1
			local i=Drawing.new("Square") i.Visible=false i.Filled=false i.Color=State.EspColor i.Thickness=2 i.ZIndex=2
			return o,i
		end)
		if ok and outer and inner then EspDrawings[plr]={Outer=outer,Inner=inner} end
	end
end

local function updateShitaroEsp()
	local cam=workspace.CurrentCamera
	for _,plr in ipairs(Players:GetPlayers()) do
		if plr~=LocalPlayer then
			if not State.EspEnabled then
				removeEspForPlayer(plr)
			else
				local char=plr.Character
				local hrp=char and char:FindFirstChild("HumanoidRootPart")
				local hum=char and char:FindFirstChildOfClass("Humanoid")
				if not char or not hrp or not hum or hum.Health<=0 then
					removeEspForPlayer(plr)
				else
					ensureEspForPlayer(plr)
					local dr=EspDrawings[plr]
					if dr and cam then
						local topPos,onTop=cam:WorldToViewportPoint(hrp.Position+Vector3.new(0,2.7,0))
						local botPos,onBot=cam:WorldToViewportPoint(hrp.Position-Vector3.new(0,3.1,0))
						if (onTop or onBot) and topPos.Z>0.1 and botPos.Z>0.1 then
							local h=math.abs(botPos.Y-topPos.Y)
							local w=h*0.58
							local x=topPos.X-(w*0.5)
							pcall(function()
								dr.Outer.Size=Vector2.new(w,h) dr.Outer.Position=Vector2.new(x,topPos.Y) dr.Outer.Visible=true
								dr.Inner.Size=Vector2.new(w,h) dr.Inner.Position=Vector2.new(x,topPos.Y) dr.Inner.Color=State.EspColor dr.Inner.Visible=true
							end)
						else
							pcall(function() dr.Outer.Visible=false dr.Inner.Visible=false end)
						end
					end
				end
			end
		end
	end
end

-- Target HUD
if guiParent:FindFirstChild("ProHub_TargetHudGui") then guiParent.ProHub_TargetHudGui:Destroy() end
local TargetHudGui=Instance.new("ScreenGui")
TargetHudGui.Name="ProHub_TargetHudGui"
TargetHudGui.ResetOnSpawn=false
TargetHudGui.Parent=guiParent

local HudFrame=Instance.new("Frame")
HudFrame.AnchorPoint=Vector2.new(0.5,0)
HudFrame.Position=UDim2.new(0.5,0,0.68,0)
HudFrame.Size=UDim2.fromOffset(220,64)
HudFrame.BackgroundColor3=Color3.fromRGB(14,14,17)
HudFrame.BackgroundTransparency=0.14
HudFrame.Visible=false
HudFrame.Parent=TargetHudGui
Instance.new("UICorner",HudFrame).CornerRadius=UDim.new(0,12)
local HudStroke=Instance.new("UIStroke",HudFrame)
HudStroke.Color=Color3.fromRGB(58,58,68)
HudStroke.Thickness=1.3

local AvatarImg=Instance.new("ImageLabel")
AvatarImg.Position=UDim2.fromOffset(8,8)
AvatarImg.Size=UDim2.fromOffset(48,48)
AvatarImg.BackgroundColor3=Color3.fromRGB(26,26,32)
AvatarImg.Parent=HudFrame
Instance.new("UICorner",AvatarImg).CornerRadius=UDim.new(0,8)

local TargetNameLbl=Instance.new("TextLabel")
TargetNameLbl.BackgroundTransparency=1
TargetNameLbl.Position=UDim2.fromOffset(64,8)
TargetNameLbl.Size=UDim2.new(1,-72,0,18)
TargetNameLbl.Font=Enum.Font.GothamBold
TargetNameLbl.Text="Target"
TargetNameLbl.TextColor3=Color3.fromRGB(245,245,250)
TargetNameLbl.TextSize=13
TargetNameLbl.TextXAlignment=Enum.TextXAlignment.Left
TargetNameLbl.TextTruncate=Enum.TextTruncate.AtEnd
TargetNameLbl.Parent=HudFrame

local TargetSubLbl=Instance.new("TextLabel")
TargetSubLbl.BackgroundTransparency=1
TargetSubLbl.Position=UDim2.fromOffset(64,26)
TargetSubLbl.Size=UDim2.new(1,-72,0,14)
TargetSubLbl.Font=Enum.Font.Gotham
TargetSubLbl.Text="HP: 100 | 0m"
TargetSubLbl.TextColor3=Color3.fromRGB(185,185,200)
TargetSubLbl.TextSize=11
TargetSubLbl.TextXAlignment=Enum.TextXAlignment.Left
TargetSubLbl.Parent=HudFrame

local HpBg=Instance.new("Frame")
HpBg.Position=UDim2.fromOffset(64,45)
HpBg.Size=UDim2.new(1,-74,0,8)
HpBg.BackgroundColor3=Color3.fromRGB(32,32,38)
HpBg.BorderSizePixel=0
HpBg.Parent=HudFrame
Instance.new("UICorner",HpBg).CornerRadius=UDim.new(1,0)

local HpFill=Instance.new("Frame")
HpFill.Size=UDim2.fromScale(1,1)
HpFill.BackgroundColor3=Color3.fromRGB(80,220,130)
HpFill.BorderSizePixel=0
HpFill.Parent=HpBg
Instance.new("UICorner",HpFill).CornerRadius=UDim.new(1,0)

local hudDragging,hudDragStart,hudStartPos=false,nil,nil
trackConn(HudFrame.InputBegan:Connect(function(inp)
	if not State.PinTargetHud and (inp.UserInputType==Enum.UserInputType.MouseButton1 or inp.UserInputType==Enum.UserInputType.Touch) then
		hudDragging,hudDragStart,hudStartPos=true,inp.Position,HudFrame.Position
	end
end))
trackConn(UserInputService.InputChanged:Connect(function(inp)
	if hudDragging and not State.PinTargetHud and (inp.UserInputType==Enum.UserInputType.MouseMovement or inp.UserInputType==Enum.UserInputType.Touch) then
		local d=inp.Position-hudDragStart
		HudFrame.Position=UDim2.new(hudStartPos.X.Scale,hudStartPos.X.Offset+d.X,hudStartPos.Y.Scale,hudStartPos.Y.Offset+d.Y)
	end
end))
trackConn(UserInputService.InputEnded:Connect(function(inp)
	if inp.UserInputType==Enum.UserInputType.MouseButton1 or inp.UserInputType==Enum.UserInputType.Touch then hudDragging=false end
end))

local lastThumbUserId,cachedThumbUrl=nil,""
local function updateTargetHud()
	HudStroke.Color=isDefaultWhite(State.ThemeColor) and Color3.fromRGB(58,58,68) or State.ThemeColor
	if not State.TargetHud then HudFrame.Visible=false return end
	local tgt=CurrentTarget
	if tgt and tgt.Character then
		local hum=tgt.Character:FindFirstChildOfClass("Humanoid")
		if hum and hum.Health>0 then
			HudFrame.Visible=true
			TargetNameLbl.Text=tgt.DisplayName
			local hp,maxHp=math.floor(hum.Health),math.max(1,math.floor(hum.MaxHealth))
			TargetSubLbl.Text=string.format("HP: %d/%d  |  %dm",hp,maxHp,math.floor(CurrentTargetDist))
			local pct=math.clamp(hp/maxHp,0,1)
			HpFill.Size=UDim2.fromScale(pct,1)
			HpFill.BackgroundColor3=Color3.fromHSV(pct*0.33,0.82,0.92)
			if lastThumbUserId~=tgt.UserId then
				lastThumbUserId=tgt.UserId
				task.spawn(function()
					local ok,url=pcall(function() return Players:GetUserThumbnailAsync(tgt.UserId,Enum.ThumbnailType.HeadShot,Enum.ThumbnailSize.Size100x100) end)
					if ok and url and lastThumbUserId==tgt.UserId then cachedThumbUrl=url AvatarImg.Image=url end
				end)
			else
				AvatarImg.Image=cachedThumbUrl
			end
			return
		end
	end
	if not State.PinTargetHud then
		HudFrame.Visible=true
		TargetNameLbl.Text=LocalPlayer.DisplayName
		TargetSubLbl.Text="Target HUD (Drag to Pin)"
		HpFill.Size=UDim2.fromScale(1,1)
		HpFill.BackgroundColor3=State.ThemeColor
	else
		HudFrame.Visible=false
	end
end

-- Optimization & Visual Controls
local OrigLighting={GlobalShadows=Lighting.GlobalShadows,FogEnd=Lighting.FogEnd,EnvironmentDiffuseScale=Lighting.EnvironmentDiffuseScale,EnvironmentSpecularScale=Lighting.EnvironmentSpecularScale,Technology=Lighting.Technology}
local DisabledPostEffects,FpsDescConn={},nil

local function optimizePart(obj)
	if obj:IsA("BasePart") then obj.CastShadow=false
	elseif obj:IsA("ParticleEmitter") or obj:IsA("Trail") or obj:IsA("Beam") or obj:IsA("Fire") or obj:IsA("Smoke") or obj:IsA("Sparkles") then obj.Enabled=false end
end

local function applyFpsBoost(enabled)
	State.FpsBoost=enabled
	task.spawn(function()
		pcall(function()
			if enabled then
				OrigLighting.GlobalShadows,OrigLighting.FogEnd,OrigLighting.EnvironmentDiffuseScale,OrigLighting.EnvironmentSpecularScale,OrigLighting.Technology=Lighting.GlobalShadows,Lighting.FogEnd,Lighting.EnvironmentDiffuseScale,Lighting.EnvironmentSpecularScale,Lighting.Technology
				Lighting.GlobalShadows,Lighting.FogEnd,Lighting.EnvironmentDiffuseScale,Lighting.EnvironmentSpecularScale,Lighting.Technology=false,9e9,0,0,Enum.Technology.Compatibility
				for _,v in ipairs(Lighting:GetChildren()) do
					if v:IsA("PostEffect") and v.Enabled then DisabledPostEffects[v]=true v.Enabled=false end
				end
				local terrain=workspace:FindFirstChildOfClass("Terrain")
				if terrain then terrain.WaterWaveSize,terrain.WaterWaveSpeed,terrain.WaterReflectance,terrain.WaterTransparency=0,0,0,0 end
				if not FpsDescConn then
					FpsDescConn=trackConn(workspace.DescendantAdded:Connect(function(d) if State.FpsBoost then optimizePart(d) end end))
				end
				settings().Rendering.QualityLevel=1
				local desc=workspace:GetDescendants()
				for i=1,#desc do
					if not State.FpsBoost or Unloaded then break end
					optimizePart(desc[i])
					if i%250==0 then task.wait() end
				end
			else
				Lighting.GlobalShadows,Lighting.FogEnd,Lighting.EnvironmentDiffuseScale,Lighting.EnvironmentSpecularScale,Lighting.Technology=OrigLighting.GlobalShadows,OrigLighting.FogEnd,OrigLighting.EnvironmentDiffuseScale,OrigLighting.EnvironmentSpecularScale,OrigLighting.Technology
				for v in pairs(DisabledPostEffects) do if v and v.Parent then v.Enabled=true end end
				table.clear(DisabledPostEffects)
			end
		end)
	end)
end

local PingLoopThread=nil
local function applyPingOptimization(enabled)
	State.PingOpt=enabled
	if PingLoopThread then pcall(task.cancel,PingLoopThread) PingLoopThread=nil end
	pcall(function() local s=settings() if s and s:FindFirstChild("Network") then s.Network.IncomingReplicationLag=0 end end)
	if enabled then
		PingLoopThread=trackThread(function()
			while State.PingOpt and not Unloaded do
				pcall(function()
					local ch=LocalPlayer.Character
					local hrp=ch and ch:FindFirstChild("HumanoidRootPart")
					if hrp then LocalPlayer.ReplicationFocus=hrp end
					local s=settings()
					if s and s:FindFirstChild("Network") then s.Network.IncomingReplicationLag=0 end
				end)
				task.wait(1.5)
			end
		end)
	else
		pcall(function() LocalPlayer.ReplicationFocus=nil end)
	end
end

local ToggleEsp=TabVisuals:Toggle({Title=L("ESP"),Value=false,Callback=function(v) State.EspEnabled=v updateShitaroEsp() end})
local PickerEspColor=TabVisuals:Colorpicker({Title=L("EspColor"),Default=State.EspColor,Callback=function(c) State.EspColor=c updateShitaroEsp() end})
local ToggleRealCrosshair=TabVisuals:Toggle({Title=L("ShowRealCrosshair"),Value=false,Callback=function(v) State.ShowRealCrosshair=v if not v then RealCrosshairGui.Enabled=false end end})
local PickerRealCrosshairColor=TabVisuals:Colorpicker({Title=L("CrosshairColor"),Default=State.CrosshairColor,Callback=function(c) State.CrosshairColor=c updateRealCrosshairStyle() end})
local SliderCrosshairSize=TabVisuals:Slider({Title=L("CrosshairSize"),Step=1,Value={Min=4,Max=40,Default=13},Callback=function(v) State.CrosshairSize=math.clamp(tonumber(v) or 13,4,40) updateRealCrosshairStyle() end})
local SliderCrosshairSpeed=TabVisuals:Slider({Title=L("CrosshairSpeed"),Step=1,Value={Min=1,Max=30,Default=8},Callback=function(v) State.CrosshairSpeed=math.clamp(tonumber(v) or 8,1,30) end})
local SliderCrosshairThickness=TabVisuals:Slider({Title=L("CrosshairThickness"),Step=1,Value={Min=1,Max=10,Default=3},Callback=function(v) State.CrosshairThickness=math.clamp(tonumber(v) or 3,1,10) updateRealCrosshairStyle() end})
local ToggleTargetHud=TabVisuals:Toggle({Title=L("TargetHud"),Value=false,Callback=function(v) State.TargetHud=v updateTargetHud() end})
local TogglePinTargetHud=TabVisuals:Toggle({Title=L("PinTargetHud"),Value=false,Callback=function(v) State.PinTargetHud=v updateTargetHud() end})
local SliderTimeOfDay=TabVisuals:Slider({Title=L("TimeOfDay"),Step=1,Value={Min=0,Max=24,Default=State.TimeOfDay},Callback=function(v)
	local val=math.clamp(math.floor((tonumber(v) or 14)+0.5),0,24)
	State.TimeOfDay=val
	timeChangedByUser=true
	Lighting.ClockTime=val
end})

local ChamStyles={"ForceField","Neon","Glass","Ghost"}
local ToggleSelfChams=TabVisuals:Toggle({Title=L("SelfChams"),Value=false,Callback=function(v) State.SelfChams=v updateAllChams() end})
local DropSelfChamsStyle=TabVisuals:Dropdown({Title=L("SelfChamsStyle"),Values=ChamStyles,Value="ForceField",Callback=function(v) State.SelfChamsStyle=v updateAllChams() end})
local PickerSelfChamsColor=TabVisuals:Colorpicker({Title=L("SelfChamsColor"),Default=State.SelfChamsColor,Callback=function(c) State.SelfChamsColor=c updateAllChams() end})

local ToggleHandChams=TabVisuals:Toggle({Title=L("HandChams"),Value=false,Callback=function(v) State.HandChams=v updateAllChams() end})
local DropHandChamsStyle=TabVisuals:Dropdown({Title=L("HandChamsStyle"),Values=ChamStyles,Value="ForceField",Callback=function(v) State.HandChamsStyle=v updateAllChams() end})
local PickerHandChamsColor=TabVisuals:Colorpicker({Title=L("HandChamsColor"),Default=State.HandChamsColor,Callback=function(c) State.HandChamsColor=c updateAllChams() end})

local ToggleGunChams=TabVisuals:Toggle({Title=L("GunChams"),Value=false,Callback=function(v) State.GunChams=v updateAllChams() end})
local DropGunChamsStyle=TabVisuals:Dropdown({Title=L("GunChamsStyle"),Values=ChamStyles,Value="ForceField",Callback=function(v) State.GunChamsStyle=v updateAllChams() end})
local PickerGunChamsColor=TabVisuals:Colorpicker({Title=L("GunChamsColor"),Default=State.GunChamsColor,Callback=function(c) State.GunChamsColor=c updateAllChams() end})

local ToggleFpsBoost=TabVisuals:Toggle({Title=L("FpsBoost"),Value=false,Callback=applyFpsBoost})
local TogglePingOpt=TabVisuals:Toggle({Title=L("PingOpt"),Value=false,Callback=applyPingOptimization})

-- Misc Tab
local ToggleSpinbot=TabMisc:Toggle({Title=L("Spinbot"),Value=false,Callback=function(v) State.Spinbot=v end})
local SliderSpinSpeed=TabMisc:Slider({Title=L("SpinSpeed"),Step=1,Value={Min=1,Max=200,Default=50},Callback=function(v) State.SpinSpeed=tonumber(v) or 50 end})
local BtnInfiniteYield=TabMisc:Button({Title=L("InfiniteYield"),Callback=function()
	if InfiniteYieldInjected or (env and env.IY_LOADED) then
		pcall(function() WindUI:Notify({Title="ProHub",Content=L("IYOnce"),Duration=2.5}) end)
		return
	end
	InfiniteYieldInjected=true
	pcall(function() WindUI:Notify({Title="ProHub",Content=L("IYDone"),Duration=2.5}) end)
	task.spawn(function()
		local s=safeHttpGet("https://raw.githubusercontent.com/EdgeIY/infiniteyield/master/source")
		if s then local fn=loadstring(s) if fn then pcall(fn) end end
	end)
end})
local ToggleSpeed=TabMisc:Toggle({Title=L("Speed"),Value=false,Callback=function(v) State.SpeedEnabled=v end})
local ToggleThirdPerson=TabMisc:Toggle({Title=L("ThirdPerson"),Value=false,Callback=applyThirdPerson})

local ToggleHitsounds
local DropSoundsType=TabMisc:Dropdown({Title=L("SoundsType"),Values={"Hitsound","Deadsound"},Value="Hitsound",Callback=function(v)
	State.SoundsType=v
	if ToggleHitsounds then pcall(function() ToggleHitsounds:SetTitle(v=="Deadsound" and "Deadsounds" or "Hitsounds") end) end
end})
ToggleHitsounds=TabMisc:Toggle({Title="Hitsounds",Value=false,Callback=function(v) State.Hitsounds=v end})
local DropHitsoundType=TabMisc:Dropdown({Title=L("HitsoundType"),Values={"Neverlose","Skeet"},Value="Neverlose",Callback=function(v) State.HitsoundType=v end})
local SliderSoundVolume=TabMisc:Slider({Title=L("SoundVolume"),Step=1,Value={Min=1,Max=10,Default=3},Callback=function(v)
	State.SoundVolume=math.clamp(math.floor((tonumber(v) or 3)+0.5),1,10)
end})

-- Configs & Settings
local ConfigFolder,SelectedConfigName,InputConfigName,MemoryConfigs="ProHub_Configs","default","default",{}
local function ensureConfigFolder()
	if type(isfolder)=="function" and type(makefolder)=="function" and not isfolder(ConfigFolder) then pcall(makefolder,ConfigFolder) end
end
ensureConfigFolder()

local function serializeColor(c) return {math.floor(c.R*255+0.5),math.floor(c.G*255+0.5),math.floor(c.B*255+0.5)} end
local function deserializeColor(t,fb) return (type(t)=="table" and #t==3) and Color3.fromRGB(t[1],t[2],t[3]) or fb end

local function getSavedConfigList()
	local names,seen={},{}
	if type(listfiles)=="function" and type(isfolder)=="function" and isfolder(ConfigFolder) then
		local ok,files=pcall(listfiles,ConfigFolder)
		if ok and type(files)=="table" then
			for _,f in ipairs(files) do
				local b=tostring(f):match("([^/\\]+)%.json$")
				if b and not seen[b] then seen[b]=true table.insert(names,b) end
			end
		end
	end
	for k in pairs(MemoryConfigs) do if not seen[k] then seen[k]=true table.insert(names,k) end end
	if #names==0 then table.insert(names,"default") end
	return names
end

local DropConfigs
local function refreshConfigDropdown()
	if DropConfigs and type(DropConfigs.Refresh)=="function" then
		pcall(function()
			local list=getSavedConfigList()
			DropConfigs:Refresh(list)
			local found=false
			for _,n in ipairs(list) do if n==SelectedConfigName then found=true break end end
			if not found and list[1] then SelectedConfigName=list[1] end
		end)
	end
end

local function saveConfigByName(name)
	if not name or name=="" then name="default" end
	local payload={}
	for k,v in pairs(State) do payload[k]=(typeof(v)=="Color3") and serializeColor(v) or v end
	local encoded=HttpService:JSONEncode(payload)
	MemoryConfigs[name]=encoded
	SelectedConfigName=name
	ensureConfigFolder()
	if type(writefile)=="function" then pcall(writefile,ConfigFolder.."/"..name..".json",encoded) end
	refreshConfigDropdown()
end

local applyLanguageToUi,PickerThemeColor

local function loadConfigByName(name)
	if isLoadingConfig or Unloaded then return end
	name=(name and name~="") and name or SelectedConfigName
	if not name or name=="" then return end
	isLoadingConfig=true
	task.spawn(function()
		pcall(function()
			local raw=MemoryConfigs[name]
			if not raw and type(readfile)=="function" and type(isfile)=="function" then
				local p=ConfigFolder.."/"..name..".json"
				if isfile(p) then local ok,d=pcall(readfile,p) if ok then raw=d end end
			end
			if not raw then return end
			local ok,data=pcall(function() return HttpService:JSONDecode(raw) end)
			if not ok or type(data)~="table" then return end

			local espCol=deserializeColor(data.EspColor,State.EspColor)
			local chCol=deserializeColor(data.CrosshairColor,State.CrosshairColor)
			local selfCol=deserializeColor(data.SelfChamsColor,State.SelfChamsColor)
			local handCol=deserializeColor(data.HandChamsColor,State.HandChamsColor)
			local gunCol=deserializeColor(data.GunChamsColor,State.GunChamsColor)
			local thmCol=deserializeColor(data.ThemeColor,State.ThemeColor)

			State.SilentMode=(data.SilentMode=="Torso") and "Torso" or "Head"
			State.HitChance=math.clamp(tonumber(data.HitChance) or 100,1,100)
			State.ShowCircle=(data.ShowCircle==true)
			CircleGui.Enabled=State.ShowCircle
			State.CircleRadius=math.clamp(tonumber(data.CircleRadius) or 90,20,400)
			updateCircleSizeVisual()
			State.NoRecoil=(data.NoRecoil==true)

			State.EspColor=espCol
			State.EspEnabled=(data.EspEnabled==true)
			updateShitaroEsp()

			State.CrosshairColor=chCol
			State.CrosshairSize=math.clamp(tonumber(data.CrosshairSize) or 13,4,40)
			State.CrosshairSpeed=math.clamp(tonumber(data.CrosshairSpeed) or 8,1,30)
			State.CrosshairThickness=math.clamp(tonumber(data.CrosshairThickness) or 3,1,10)
			State.ShowRealCrosshair=(data.ShowRealCrosshair==true)
			if not State.ShowRealCrosshair then RealCrosshairGui.Enabled=false end
			updateRealCrosshairStyle()

			State.TargetHud=(data.TargetHud==true)
			State.PinTargetHud=(data.PinTargetHud==true)
			updateTargetHud()

			if data.TimeOfDay~=nil then
				State.TimeOfDay=math.clamp(math.floor((tonumber(data.TimeOfDay) or State.TimeOfDay)+0.5),0,24)
				timeChangedByUser=true
				Lighting.ClockTime=State.TimeOfDay
			end

			State.SelfChams=(data.SelfChams==true)
			State.SelfChamsStyle=data.SelfChamsStyle or "ForceField"
			State.SelfChamsColor=selfCol

			State.HandChams=(data.HandChams==true)
			State.HandChamsStyle=data.HandChamsStyle or "ForceField"
			State.HandChamsColor=handCol

			State.GunChams=(data.GunChams==true)
			State.GunChamsStyle=data.GunChamsStyle or "ForceField"
			State.GunChamsColor=gunCol
			updateAllChams()

			State.SpinSpeed=math.clamp(tonumber(data.SpinSpeed) or 50,1,200)
			State.Spinbot=(data.Spinbot==true)
			State.SpeedEnabled=(data.SpeedEnabled==true)
			State.ThirdPerson=(data.ThirdPerson==true)
			applyThirdPerson(State.ThirdPerson)
			State.SoundsType=(data.SoundsType=="Deadsound") and "Deadsound" or "Hitsound"
			State.Hitsounds=(data.Hitsounds==true)
			State.HitsoundType=(data.HitsoundType=="Skeet") and "Skeet" or "Neverlose"
			State.SoundVolume=math.clamp(math.floor((tonumber(data.SoundVolume) or 3)+0.5),1,10)

			local newSA=(data.SilentAim==true)
			if State.SilentAim~=newSA then toggleAimbot(newSA) end
			local newFB=(data.FpsBoost==true)
			if State.FpsBoost~=newFB then applyFpsBoost(newFB) end
			local newPO=(data.PingOpt==true)
			if State.PingOpt~=newPO then applyPingOptimization(newPO) end

			if data.Language and Languages[data.Language] and State.Language~=data.Language then
				State.Language=data.Language
				if applyLanguageToUi then applyLanguageToUi() end
			end

			pcall(function() ToggleSilentAim:Set(State.SilentAim) end)
			pcall(function() DropSilentMode:Set(State.SilentMode) end)
			pcall(function() SliderHitChance:Set(State.HitChance) end)
			pcall(function() ToggleShowCircle:Set(State.ShowCircle) end)
			pcall(function() SliderCircleSize:Set(State.CircleRadius) end)
			pcall(function() ToggleNoRecoil:Set(State.NoRecoil) end)
			pcall(function() ToggleEsp:Set(State.EspEnabled) end)
			pcall(function() if PickerEspColor.Set then PickerEspColor:Set(espCol) end end)
			pcall(function() if PickerRealCrosshairColor.Set then PickerRealCrosshairColor:Set(chCol) end end)
			pcall(function() SliderCrosshairSize:Set(State.CrosshairSize) end)
			pcall(function() SliderCrosshairSpeed:Set(State.CrosshairSpeed) end)
			pcall(function() SliderCrosshairThickness:Set(State.CrosshairThickness) end)
			pcall(function() ToggleRealCrosshair:Set(State.ShowRealCrosshair) end)
			pcall(function() ToggleTargetHud:Set(State.TargetHud) end)
			pcall(function() TogglePinTargetHud:Set(State.PinTargetHud) end)
			pcall(function() SliderTimeOfDay:Set(State.TimeOfDay) end)
			pcall(function() ToggleSelfChams:Set(State.SelfChams) end)
			pcall(function() DropSelfChamsStyle:Set(State.SelfChamsStyle) end)
			pcall(function() if PickerSelfChamsColor.Set then PickerSelfChamsColor:Set(selfCol) end end)
			pcall(function() ToggleHandChams:Set(State.HandChams) end)
			pcall(function() DropHandChamsStyle:Set(State.HandChamsStyle) end)
			pcall(function() if PickerHandChamsColor.Set then PickerHandChamsColor:Set(handCol) end end)
			pcall(function() ToggleGunChams:Set(State.GunChams) end)
			pcall(function() DropGunChamsStyle:Set(State.GunChamsStyle) end)
			pcall(function() if PickerGunChamsColor.Set then PickerGunChamsColor:Set(gunCol) end end)
			pcall(function() ToggleFpsBoost:Set(State.FpsBoost) end)
			pcall(function() TogglePingOpt:Set(State.PingOpt) end)
			pcall(function() SliderSpinSpeed:Set(State.SpinSpeed) end)
			pcall(function() ToggleSpinbot:Set(State.Spinbot) end)
			pcall(function() ToggleSpeed:Set(State.SpeedEnabled) end)
			pcall(function() ToggleThirdPerson:Set(State.ThirdPerson) end)
			pcall(function() DropSoundsType:Set(State.SoundsType) end)
			pcall(function() ToggleHitsounds:SetTitle(State.SoundsType=="Deadsound" and "Deadsounds" or "Hitsounds") end)
			pcall(function() DropHitsoundType:Set(State.HitsoundType) end)
			pcall(function() SliderSoundVolume:Set(State.SoundVolume) end)
			pcall(function() ToggleHitsounds:Set(State.Hitsounds) end)
			if not colorsEqual(State.ThemeColor,thmCol) then
				applyWindTheme(thmCol)
				pcall(function() if PickerThemeColor.Set then PickerThemeColor:Set(thmCol) end end)
			end
		end)
		isLoadingConfig=false
	end)
end

local function deleteConfigByName(name)
	if not name or name=="" then return end
	MemoryConfigs[name]=nil
	if type(delfile)=="function" and type(isfile)=="function" then
		local p=ConfigFolder.."/"..name..".json"
		if isfile(p) then pcall(delfile,p) end
	end
	refreshConfigDropdown()
end

local DropLanguage=TabSettings:Dropdown({Title=L("LangTitle"),Values={"Русский","English","العربية","中文","한국어"},Value="Русский",Callback=function(v)
	if not isLoadingConfig and Languages[v] then State.Language=v if applyLanguageToUi then applyLanguageToUi() end end
end})
PickerThemeColor=TabSettings:Colorpicker({Title=L("ThemeColor"),Default=State.ThemeColor,Callback=function(c) if not isLoadingConfig then applyWindTheme(c) end end})
local InputCfg=TabSettings:Input({Title=L("ConfigName"),Placeholder="default",Callback=function(txt) if txt and txt~="" then InputConfigName=txt end end})
DropConfigs=TabSettings:Dropdown({Title=L("SelectConfig"),Values=getSavedConfigList(),Value=getSavedConfigList()[1] or "default",Callback=function(v) SelectedConfigName=v end})
local BtnSaveCfg=TabSettings:Button({Title=L("SaveCfg"),Callback=function() saveConfigByName(InputConfigName) end})
local BtnLoadCfg=TabSettings:Button({Title=L("LoadCfg"),Callback=function() loadConfigByName(SelectedConfigName) end})
local BtnDeleteCfg=TabSettings:Button({Title=L("DeleteCfg"),Callback=function() deleteConfigByName(SelectedConfigName) end})

local function unloadScript()
	if Unloaded then return end
	Unloaded=true
	State.SilentAim,State.ShowCircle,State.EspEnabled,State.ShowRealCrosshair,State.TargetHud,State.Spinbot,State.SpeedEnabled,State.NoRecoil,State.Hitsounds,State.ThirdPerson,State.SelfChams,State.HandChams,State.GunChams=false,false,false,false,false,false,false,false,false,false,false,false,false
	pcall(function() RunService:UnbindFromRenderStep("ProHub_ThirdPersonCam") end)
	if aimbotThread then pcall(task.cancel,aimbotThread) aimbotThread=nil end
	for _,c in ipairs(Connections) do pcall(function() c:Disconnect() end) end
	table.clear(Connections)
	for _,cn in ipairs(LocalToolConns) do pcall(function() cn:Disconnect() end) end
	table.clear(LocalToolConns)
	for plr in pairs(PlayerConns) do clearPlayerConns(plr) end
	for _,t in ipairs(Threads) do pcall(task.cancel,t) end
	table.clear(Threads)
	for _,plr in ipairs(Players:GetPlayers()) do removeEspForPlayer(plr) end
	updateAllChams()
	if State.FpsBoost then applyFpsBoost(false) end
	if State.PingOpt then applyPingOptimization(false) end
	applyThirdPerson(false)
	if timeChangedByUser then pcall(function() Lighting.ClockTime=InitialClockTime end) end
	for _,g in ipairs({CircleGui,RealCrosshairGui,TargetHudGui}) do pcall(function() if g and g.Parent then g:Destroy() end end) end
	pcall(function() Window:Destroy() end)
	if env then env.ProHubUnload=nil end
end
if env then env.ProHubUnload=unloadScript end

local BtnUnload=TabSettings:Button({Title=L("Unload"),Callback=unloadScript})

applyLanguageToUi=function()
	updateMainParagraphs()
	pcall(function() TabMain:SetTitle(L("Main")) end)
	pcall(function() TabCombat:SetTitle(L("Combat")) end)
	pcall(function() TabVisuals:SetTitle(L("Visuals")) end)
	pcall(function() TabMisc:SetTitle(L("Misc")) end)
	pcall(function() TabSettings:SetTitle(L("Settings")) end)
	pcall(function() ToggleSilentAim:SetTitle(L("SilentAim")) end)
	pcall(function() DropSilentMode:SetTitle(L("SilentMode")) end)
	pcall(function() SliderHitChance:SetTitle(L("HitChance")) end)
	pcall(function() ToggleShowCircle:SetTitle(L("ShowCircle")) end)
	pcall(function() SliderCircleSize:SetTitle(L("CircleSize")) end)
	pcall(function() ToggleNoRecoil:SetTitle(L("NoRecoil")) end)
	pcall(function() ToggleEsp:SetTitle(L("ESP")) end)
	pcall(function() PickerEspColor:SetTitle(L("EspColor")) end)
	pcall(function() ToggleRealCrosshair:SetTitle(L("ShowRealCrosshair")) end)
	pcall(function() PickerRealCrosshairColor:SetTitle(L("CrosshairColor")) end)
	pcall(function() SliderCrosshairSize:SetTitle(L("CrosshairSize")) end)
	pcall(function() SliderCrosshairSpeed:SetTitle(L("CrosshairSpeed")) end)
	pcall(function() SliderCrosshairThickness:SetTitle(L("CrosshairThickness")) end)
	pcall(function() ToggleTargetHud:SetTitle(L("TargetHud")) end)
	pcall(function() TogglePinTargetHud:SetTitle(L("PinTargetHud")) end)
	pcall(function() SliderTimeOfDay:SetTitle(L("TimeOfDay")) end)
	pcall(function() ToggleSelfChams:SetTitle(L("SelfChams")) end)
	pcall(function() DropSelfChamsStyle:SetTitle(L("SelfChamsStyle")) end)
	pcall(function() PickerSelfChamsColor:SetTitle(L("SelfChamsColor")) end)
	pcall(function() ToggleHandChams:SetTitle(L("HandChams")) end)
	pcall(function() DropHandChamsStyle:SetTitle(L("HandChamsStyle")) end)
	pcall(function() PickerHandChamsColor:SetTitle(L("HandChamsColor")) end)
	pcall(function() ToggleGunChams:SetTitle(L("GunChams")) end)
	pcall(function() DropGunChamsStyle:SetTitle(L("GunChamsStyle")) end)
	pcall(function() PickerGunChamsColor:SetTitle(L("GunChamsColor")) end)
	pcall(function() ToggleFpsBoost:SetTitle(L("FpsBoost")) end)
	pcall(function() TogglePingOpt:SetTitle(L("PingOpt")) end)
	pcall(function() ToggleSpinbot:SetTitle(L("Spinbot")) end)
	pcall(function() SliderSpinSpeed:SetTitle(L("SpinSpeed")) end)
	pcall(function() BtnInfiniteYield:SetTitle(L("InfiniteYield")) end)
	pcall(function() ToggleSpeed:SetTitle(L("Speed")) end)
	pcall(function() ToggleThirdPerson:SetTitle(L("ThirdPerson")) end)
	pcall(function() DropSoundsType:SetTitle(L("SoundsType")) end)
	pcall(function() ToggleHitsounds:SetTitle(State.SoundsType=="Deadsound" and "Deadsounds" or "Hitsounds") end)
	pcall(function() DropHitsoundType:SetTitle(L("HitsoundType")) end)
	pcall(function() SliderSoundVolume:SetTitle(L("SoundVolume")) end)
	pcall(function() DropLanguage:SetTitle(L("LangTitle")) end)
	pcall(function() PickerThemeColor:SetTitle(L("ThemeColor")) end)
	pcall(function() InputCfg:SetTitle(L("ConfigName")) end)
	pcall(function() DropConfigs:SetTitle(L("SelectConfig")) end)
	pcall(function() BtnSaveCfg:SetTitle(L("SaveCfg")) end)
	pcall(function() BtnLoadCfg:SetTitle(L("LoadCfg")) end)
	pcall(function() BtnDeleteCfg:SetTitle(L("DeleteCfg")) end)
	pcall(function() BtnUnload:SetTitle(L("Unload")) end)
end

trackConn(Players.PlayerRemoving:Connect(function(plr)
	clearPlayerConns(plr)
	removeEspForPlayer(plr)
	directHitStamps[plr]=nil
	lastDamagedByMe[plr]=nil
	if CurrentTarget==plr then CurrentTarget,CurrentTargetPart,CurrentTargetDist=nil,nil,0 end
end))

local lastCamLook,crosshairAngle=nil,0
trackConn(RunService.RenderStepped:Connect(function(rawDt)
	if Unloaded then return end
	local dt=math.min(rawDt,0.05)

	frameCounter=frameCounter+1
	local now=tick()
	if (now-lastFpsClock)>=0.5 then
		currentFps=math.floor(frameCounter/(now-lastFpsClock)+0.5)
		frameCounter=0
		lastFpsClock=now
	end

	local cam=workspace.CurrentCamera
	if State.NoRecoil and cam and not State.ThirdPerson then
		local curLook=cam.CFrame.LookVector
		if lastCamLook and not State.SilentAim then
			local dy=curLook.Y-lastCamLook.Y
			if dy>0.008 and dy<0.18 and math.abs(curLook.X-lastCamLook.X)<0.03 then
				cam.CFrame=CFrame.new(cam.CFrame.Position,cam.CFrame.Position+Vector3.new(curLook.X,lastCamLook.Y,curLook.Z).Unit)
			end
		end
		lastCamLook=cam.CFrame.LookVector
	else
		lastCamLook=nil
	end

	if State.ShowRealCrosshair and State.SilentAim and CurrentTargetPart and CurrentTargetPart.Parent and cam then
		local sp,on=cam:WorldToViewportPoint(CurrentTargetPart.Position)
		if on and sp.Z>0.1 then
			crosshairAngle=(crosshairAngle+(dt*State.CrosshairSpeed*45))%360
			RealCrosshairHolder.Position=UDim2.fromOffset(sp.X,sp.Y)
			RealCrosshairHolder.Rotation=crosshairAngle
			RealCrosshairGui.Enabled=true
		else
			RealCrosshairGui.Enabled=false
		end
	else
		RealCrosshairGui.Enabled=false
	end

	updateShitaroEsp()
	updateTargetHud()
	if State.SelfChams or State.HandChams or State.GunChams then
		updateAllChams()
	end
end))

trackConn(RunService.Heartbeat:Connect(function(rawDt)
	if Unloaded then return end
	local dt=math.min(rawDt,0.05)

	if timeChangedByUser and Lighting.ClockTime~=State.TimeOfDay then
		Lighting.ClockTime=State.TimeOfDay
	end

	local ch=LocalPlayer.Character
	if not ch then return end
	local hrp=ch:FindFirstChild("HumanoidRootPart")
	local hum=ch:FindFirstChildOfClass("Humanoid")

	if State.Spinbot and hrp and hum and hum.Health>0 then
		hrp.CFrame=hrp.CFrame*CFrame.Angles(0,math.rad(State.SpinSpeed),0)
	end

	if State.SpeedEnabled and hrp and hum and hum.Health>0 then
		local md=hum.MoveDirection
		if md.Magnitude>0.05 then
			hrp.CFrame=hrp.CFrame+(md.Unit*3*dt)
		end
	end
end))
