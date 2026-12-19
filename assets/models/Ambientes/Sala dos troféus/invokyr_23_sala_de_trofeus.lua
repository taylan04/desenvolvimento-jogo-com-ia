--[[
INVOKYR - Script 23: Instalar a SALA DE TROFEUS (sala comum, 3 x 4 celulas)
==============================================================================
  1. Importe o SalaDeTrofeus.glb (Home > Import 3D). Ele ja fica selecionado no fim da importacao.
  2. Rode este script na BARRA DE COMANDOS (View > Command Bar), com o jogo PARADO.

O que faz (pode rodar de novo sem duplicar nada):
  - Monta a sala "SalaDeTrofeus" em ServerStorage > Invokyr_Salas (a peca que o gerador vai usar)
    e uma copia para testar, "Previa_SalaDeTrofeus", em Workspace > Invokyr > Mansao > Salas.
  - As 253 pecas sao conferidas uma a uma contra as medidas do Blender.
  - Quatro portas no padrao da casa (N e S no meio, L e O como na Sala de Bilhar), com o ConfigurarPortas.
  - Escura como o Banheiro e a Capela (atributos Escuridao e Exposicao): so a lareira, o lustre
    de galhadas, o candelabro, as arandelas e a luz fraca das vitrines.
  - Olhos vermelhos do yeti, fogo e brasas brilham (Neon). Redoma e vitrines de vidro de verdade.
  - 6 gavetas que abrem (dados): 2 em cada vitrine e 2 na mesa central.
  - 4 lugares de totem: consolo da lareira, mesa central, bau de caca e o alto da vitrine.
  - Nada e apagado: a versao anterior e a importacao vao para ServerStorage > Invokyr_Backup.
]]

local CONFIG = {
	PREVIA = Vector3.new(1120, 0.594, -110),
	-- S aberta para entrar; N, L e O fechadas (aparecem como porta). Lado omitido = parede lisa.
	PREVIA_PORTAS = { S = 100, N = 0, L = 0, O = 0 },
	MOSTRAR_COLISOES = false,
	MOSTRAR_ESCONDERIJOS = false,
	-- true = o Script 09 tambem esconde totens e dados na previa
	PREVIA_COM_ESCONDERIJOS = false,
}

-- ================================================================== guarda
local RunService = game:GetService("RunService")
if RunService:IsRunning() then
	error("[Invokyr] Pare o jogo (Stop) antes de rodar o Script 23. Em Play nada do que ele monta fica salvo.")
end
local Selection = game:GetService("Selection")
local ServerStorage = game:GetService("ServerStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local CollectionService = game:GetService("CollectionService")
local ChangeHistoryService = game:GetService("ChangeHistoryService")
local V, CF, C3 = Vector3.new, CFrame.new, Color3.fromRGB

-- ================================================================== dados (gerados do Blender)
local CELULAS = {3, 4}
local PECAS = {
	["Abre_Mesa_Gaveta1__Latao"] = {V(1.775,2.52,-0.1), V(0.15,0.19,0.19)},
	["Abre_Mesa_Gaveta1__Nogueira"] = {V(0.95,2.525,-0.1), V(1.5,0.51,2.4)},
	["Abre_Mesa_Gaveta2__Latao"] = {V(1.775,2.52,-2.9), V(0.15,0.19,0.19)},
	["Abre_Mesa_Gaveta2__Nogueira"] = {V(0.95,2.525,-2.9), V(1.5,0.51,2.4)},
	["Abre_Vitrine1_Gaveta1__Latao"] = {V(13.665,1.9,16.39), V(0.15,0.19,0.19)},
	["Abre_Vitrine1_Gaveta1__Nogueira"] = {V(14.46,1.9,16.39), V(1.44,1.1,2.22)},
	["Abre_Vitrine1_Gaveta2__Latao"] = {V(13.665,1.9,14.01), V(0.15,0.19,0.19)},
	["Abre_Vitrine1_Gaveta2__Nogueira"] = {V(14.46,1.9,14.01), V(1.44,1.1,2.22)},
	["Abre_Vitrine2_Gaveta1__Latao"] = {V(13.665,1.9,9.79), V(0.15,0.19,0.19)},
	["Abre_Vitrine2_Gaveta1__Nogueira"] = {V(14.46,1.9,9.79), V(1.44,1.1,2.22)},
	["Abre_Vitrine2_Gaveta2__Latao"] = {V(13.665,1.9,7.41), V(0.15,0.19,0.19)},
	["Abre_Vitrine2_Gaveta2__Nogueira"] = {V(14.46,1.9,7.41), V(1.44,1.1,2.22)},
	["Arandela__Chama"] = {V(0,8,0), V(29.32,0.34,40.32)},
	["Arandela__Latao"] = {V(0,7.002,0), V(30.4,0.536,41.4)},
	["Arandela__Marfim"] = {V(0,7.54,0), V(29.36,0.58,40.36)},
	["Armas__Aco"] = {V(-15.18,5.375,-13.606), V(0.105,3.375,3.613)},
	["Armas__Ebanizada"] = {V(-15.38,5.9,-14.5), V(0.24,5.2,7.5)},
	["Armas__Latao"] = {V(-15.18,6.065,-14.085), V(0.487,4.37,4.57)},
	["Armas__Nogueira"] = {V(-15.399,5.9,-14.5), V(0.558,5,7.2)},
	["Bau__Ebanizada"] = {V(-14.535,0.125,-14.5), V(1.87,0.25,4.1)},
	["Bau__Ferro"] = {V(-14.505,1.11,-14.5), V(1.95,1.82,3.2)},
	["Bau__Latao"] = {V(-13.525,1.6,-14.5), V(0.05,0.5,0.5)},
	["Bau__Nogueira"] = {V(-14.51,1.1,-14.5), V(1.92,1.8,4.16)},
	["Cabeca_Cervo1__Chifre"] = {V(13.377,13.813,15.2), V(1.351,4.021,3.328)},
	["Cabeca_Cervo1__Focinho"] = {V(11.734,11.103,15.2), V(0.153,0.223,0.349)},
	["Cabeca_Cervo1__Latao"] = {V(14.945,9.236,15.2), V(0.03,0.16,0.55)},
	["Cabeca_Cervo1__Nogueira"] = {V(15.08,10.213,15.2), V(0.24,3.255,2.402)},
	["Cabeca_Cervo1__OlhoVidro"] = {V(13.099,11.595,15.199), V(0.182,0.119,0.862)},
	["Cabeca_Cervo1__PeloCervo"] = {V(13.372,10.371,15.2), V(3.385,3.324,1.754)},
	["Cabeca_Cervo2__Chifre"] = {V(13.532,13.504,8.6), V(1.221,3.632,3.007)},
	["Cabeca_Cervo2__Focinho"] = {V(12.051,11.054,8.6), V(0.139,0.202,0.315)},
	["Cabeca_Cervo2__Latao"] = {V(14.945,9.368,8.6), V(0.03,0.16,0.55)},
	["Cabeca_Cervo2__Nogueira"] = {V(15.08,10.25,8.6), V(0.24,2.94,2.17)},
	["Cabeca_Cervo2__OlhoVidro"] = {V(13.281,11.498,8.598), V(0.165,0.108,0.778)},
	["Cabeca_Cervo2__PeloCervo"] = {V(13.523,10.394,8.6), V(3.055,3.001,1.584)},
	["Cabeca_Jacare__Latao"] = {V(-8.6,8.436,-20.445), V(0.55,0.16,0.03)},
	["Cabeca_Jacare__Marfim"] = {V(-8.6,8.767,-17.36), V(1.134,1.161,2.97)},
	["Cabeca_Jacare__Nogueira"] = {V(-8.6,9.3,-20.58), V(3.04,2.88,0.24)},
	["Cabeca_Jacare__OlhoJacare"] = {V(-8.6,9.925,-18.841), V(1.082,0.18,0.258)},
	["Cabeca_Jacare__PeleJacare"] = {V(-8.599,9.018,-18.075), V(1.761,1.956,4.977)},
	["Cabeca_Jacare__PlantaBoca"] = {V(-8.6,8.972,-17.76), V(0.802,0.785,2.962)},
	["Cabeca_Javali__Focinho"] = {V(12.179,10.228,-12.5), V(0.149,0.387,0.496)},
	["Cabeca_Javali__Latao"] = {V(14.945,9.283,-12.5), V(0.03,0.16,0.55)},
	["Cabeca_Javali__Marfim"] = {V(12.662,10.309,-12.5), V(0.362,0.665,1.091)},
	["Cabeca_Javali__Nogueira"] = {V(15.08,10.213,-12.5), V(0.24,3.1,2.48)},
	["Cabeca_Javali__OlhoVidro"] = {V(13.417,10.891,-12.502), V(0.11,0.11,0.972)},
	["Cabeca_Javali__PeloJavali"] = {V(13.595,10.396,-12.504), V(2.954,2.875,1.739)},
	["Cabeca_Lobo__Focinho"] = {V(-12.501,11.258,-14.5), V(0.18,0.191,0.27)},
	["Cabeca_Lobo__Latao"] = {V(-14.945,9.725,-14.5), V(0.03,0.16,0.55)},
	["Cabeca_Lobo__Marfim"] = {V(-12.847,10.842,-14.5), V(0.618,0.418,0.328)},
	["Cabeca_Lobo__Nogueira"] = {V(-15.08,10.625,-14.5), V(0.24,3,2.325)},
	["Cabeca_Lobo__OlhoAmbar"] = {V(-13.284,11.524,-14.502), V(0.141,0.093,0.512)},
	["Cabeca_Lobo__PeloLobo"] = {V(-13.722,10.781,-14.502), V(2.73,2.776,1.72)},
	["Cabeca_Lobo__PlantaBoca"] = {V(-13.03,10.925,-14.5), V(0.876,0.208,0.266)},
	["Cabeca_Planta__Espinho"] = {V(8.8,9.6,-17.039), V(2.633,2.853,1.324)},
	["Cabeca_Planta__Latao"] = {V(8.8,8.082,-20.445), V(0.55,0.16,0.03)},
	["Cabeca_Planta__Nogueira"] = {V(8.8,9.27,-20.58), V(3.3,3.96,0.24)},
	["Cabeca_Planta__Planta"] = {V(8.826,9.6,-18.821), V(2.366,3.533,3.482)},
	["Cabeca_Planta__PlantaBoca"] = {V(8.8,9.6,-17.769), V(2.084,2.714,1.833)},
	["Cabeca_Yeti__Latao"] = {V(-13.945,8.128,9), V(0.03,0.16,0.55)},
	["Cabeca_Yeti__Marfim"] = {V(-11.344,9.334,9), V(0.345,0.805,0.961)},
	["Cabeca_Yeti__Nogueira"] = {V(-14.08,9.65,9), V(0.24,5.075,4.375)},
	["Cabeca_Yeti__OlhoVermelho"] = {V(-11.6,10.77,9), V(0.302,0.298,1.146)},
	["Cabeca_Yeti__PeleYeti"] = {V(-11.787,9.962,9.001), V(1.502,2.806,1.749)},
	["Cabeca_Yeti__PeloBranco"] = {V(-12.799,9.988,9.005), V(2.901,5.031,3.886)},
	["Cabeca_Yeti__PlantaBoca"] = {V(-11.788,9.295,9), V(1.033,0.958,1.044)},
	["Candelabro__Chama"] = {V(-0.9,5.38,-4.125), V(0.976,0.34,0.36)},
	["Candelabro__Latao"] = {V(-0.9,3.89,-4.231), V(1.106,1.48,0.703)},
	["Candelabro__Marfim"] = {V(-0.9,4.92,-4.125), V(1.006,0.58,0.39)},
	["Castical_de_pe__Chama"] = {V(8.2,5.57,-19.287), V(0.889,0.54,0.335)},
	["Castical_de_pe__Ferro"] = {V(8.2,2.415,-19.4), V(1.1,4.83,1.046)},
	["Castical_de_pe__Marfim"] = {V(8.2,5.17,-19.287), V(0.919,0.68,0.365)},
	["Cimalha_L__Latao"] = {V(15.33,15.215,0), V(0.34,0.07,42)},
	["Cimalha_L__Nogueira"] = {V(15.19,15.625,0), V(0.62,0.75,42)},
	["Cimalha_N__Latao"] = {V(0,15.215,-20.83), V(31,0.07,0.34)},
	["Cimalha_N__Nogueira"] = {V(0,15.625,-20.69), V(31,0.75,0.62)},
	["Cimalha_O__Latao"] = {V(-15.33,15.215,0), V(0.34,0.07,42)},
	["Cimalha_O__Nogueira"] = {V(-15.19,15.625,0), V(0.62,0.75,42)},
	["Cimalha_S__Latao"] = {V(0,15.215,20.83), V(31,0.07,0.34)},
	["Cimalha_S__Nogueira"] = {V(0,15.625,20.69), V(31,0.75,0.62)},
	["Consolo__Chama"] = {V(-14.5,6.94,9), V(0.12,0.34,8.72)},
	["Consolo__Latao"] = {V(-14.43,6.025,9), V(0.58,0.951,9.018)},
	["Consolo__Marfim"] = {V(-14.5,6.515,9), V(0.18,0.53,8.78)},
	["Consolo__Nogueira"] = {V(-14.55,6.125,11.1), V(0.7,1.15,1)},
	["Corneta_Vitrine1__Latao"] = {V(14.78,4.672,13.926), V(0.589,0.621,1.611)},
	["Corneta_Vitrine2__Latao"] = {V(14.78,4.672,7.326), V(0.589,0.621,1.611)},
	["Coruja__Garra"] = {V(0,3.969,0.578), V(0.244,0.882,0.127)},
	["Coruja__Nogueira"] = {V(-0.047,3.532,0.508), V(1.002,0.132,0.135)},
	["Coruja__OlhoAmbar"] = {V(0,4.456,0.616), V(0.349,0.1,0.103)},
	["Coruja__PeloCervo"] = {V(0,4.133,0.393), V(0.644,1.166,0.526)},
	["Fecho_L__DamascoVerde"] = {V(15.997,4.5,-5.5), V(0.825,9,4.87)},
	["Fecho_L__Ebanizada"] = {V(15.32,1.905,-5.5), V(0.44,3.81,4.87)},
	["Fecho_L__Nogueira"] = {V(15.275,2.15,-5.5), V(0.41,3.62,4.87)},
	["Fecho_L__Talha"] = {V(15.347,2.16,-5.5), V(0.035,2.42,4.49)},
	["Fecho_N__DamascoVerde"] = {V(0,4.5,-21.497), V(4.87,9,0.825)},
	["Fecho_N__Ebanizada"] = {V(0,1.905,-20.82), V(4.87,3.81,0.44)},
	["Fecho_N__Nogueira"] = {V(0,2.15,-20.775), V(4.87,3.62,0.41)},
	["Fecho_N__Talha"] = {V(0,2.16,-20.847), V(4.49,2.42,0.035)},
	["Fecho_O__DamascoVerde"] = {V(-15.997,4.5,-5.5), V(0.825,9,4.87)},
	["Fecho_O__Ebanizada"] = {V(-15.32,1.905,-5.5), V(0.44,3.81,4.87)},
	["Fecho_O__Nogueira"] = {V(-15.275,2.15,-5.5), V(0.41,3.62,4.87)},
	["Fecho_O__Talha"] = {V(-15.347,2.16,-5.5), V(0.035,2.42,4.49)},
	["Fecho_S__DamascoVerde"] = {V(0,4.5,21.497), V(4.87,9,0.825)},
	["Fecho_S__Ebanizada"] = {V(0,1.905,20.82), V(4.87,3.81,0.44)},
	["Fecho_S__Nogueira"] = {V(0,2.15,20.775), V(4.87,3.62,0.41)},
	["Fecho_S__Talha"] = {V(0,2.16,20.847), V(4.49,2.42,0.035)},
	["Fogo__Brasa"] = {V(-14.55,0.27,9), V(0.9,0.1,3)},
	["Fogo__Chama"] = {V(-14.525,1.559,8.825), V(0.95,2.019,2.55)},
	["Galhada1__Chifre"] = {V(-13.2,9.593,20.114), V(1.571,1.556,0.542)},
	["Galhada1__Latao"] = {V(-13.2,7.925,20.505), V(0.55,0.16,0.03)},
	["Galhada1__Nogueira"] = {V(-13.2,8.413,20.61), V(1.25,1.625,0.18)},
	["Galhada1__Osso"] = {V(-13.202,8.585,19.952), V(0.502,0.656,1.139)},
	["Galhada2__Chifre"] = {V(13.2,9.672,20.03), V(1.696,1.68,0.686)},
	["Galhada2__Latao"] = {V(13.2,7.871,20.505), V(0.55,0.16,0.03)},
	["Galhada2__Nogueira"] = {V(13.2,8.398,20.61), V(1.35,1.755,0.18)},
	["Galhada2__Osso"] = {V(13.199,8.585,19.905), V(0.541,0.706,1.228)},
	["Galhada3__Chifre"] = {V(-8.198,14.023,19.878), V(1.843,2.148,0.969)},
	["Galhada3__Latao"] = {V(-8.2,11.917,20.505), V(0.55,0.16,0.03)},
	["Galhada3__Nogueira"] = {V(-8.2,12.483,20.61), V(1.45,1.885,0.18)},
	["Galhada3__Osso"] = {V(-8.199,12.683,19.861), V(0.583,0.761,1.322)},
	["Galhada4__Chifre"] = {V(8.2,13.693,20.114), V(1.571,1.556,0.542)},
	["Galhada4__Latao"] = {V(8.2,12.025,20.505), V(0.55,0.16,0.03)},
	["Galhada4__Nogueira"] = {V(8.2,12.512,20.61), V(1.25,1.625,0.18)},
	["Galhada4__Osso"] = {V(8.201,12.687,19.95), V(0.502,0.656,1.141)},
	["Galhada5__Chifre"] = {V(-13.6,9.672,-20.03), V(1.696,1.68,0.686)},
	["Galhada5__Latao"] = {V(-13.6,7.871,-20.505), V(0.55,0.16,0.03)},
	["Galhada5__Nogueira"] = {V(-13.6,8.398,-20.61), V(1.35,1.755,0.18)},
	["Galhada5__Osso"] = {V(-13.599,8.584,-19.905), V(0.541,0.706,1.232)},
	["Galhada6__Chifre"] = {V(13.398,13.923,-19.878), V(1.843,2.148,0.969)},
	["Galhada6__Latao"] = {V(13.4,11.817,-20.505), V(0.55,0.16,0.03)},
	["Galhada6__Nogueira"] = {V(13.4,12.383,-20.61), V(1.45,1.885,0.18)},
	["Galhada6__Osso"] = {V(13.401,12.585,-19.861), V(0.584,0.764,1.319)},
	["Lambri_L__Ebanizada"] = {V(15.31,2.18,0), V(0.38,4.36,42)},
	["Lambri_L__Latao"] = {V(15.24,9.875,-5.5), V(0.52,0.05,6.77)},
	["Lambri_L__Nogueira"] = {V(15.25,4.925,0), V(0.5,9.85,42)},
	["Lambri_L__Talha"] = {V(15.205,2.225,0), V(0.03,2.95,41.4)},
	["Lambri_N__Ebanizada"] = {V(0,2.18,-20.81), V(31,4.36,0.38)},
	["Lambri_N__Latao"] = {V(0,9.875,-20.74), V(6.77,0.05,0.52)},
	["Lambri_N__Nogueira"] = {V(0,4.925,-20.75), V(31,9.85,0.5)},
	["Lambri_N__Talha"] = {V(0,2.225,-20.705), V(30.4,2.95,0.03)},
	["Lambri_O__Ebanizada"] = {V(-15.31,2.18,0), V(0.38,4.36,42)},
	["Lambri_O__Latao"] = {V(-15.24,9.875,-5.5), V(0.52,0.05,6.77)},
	["Lambri_O__Nogueira"] = {V(-15.25,4.925,0), V(0.5,9.85,42)},
	["Lambri_O__Talha"] = {V(-15.205,2.225,0), V(0.03,2.95,41.4)},
	["Lambri_S__Ebanizada"] = {V(0,2.18,20.81), V(31,4.36,0.38)},
	["Lambri_S__Latao"] = {V(0,9.875,20.74), V(6.77,0.05,0.52)},
	["Lambri_S__Nogueira"] = {V(0,4.925,20.75), V(31,9.85,0.5)},
	["Lambri_S__Talha"] = {V(0,2.225,20.705), V(30.4,2.95,0.03)},
	["Lareira__Acanto"] = {V(-13.78,4.35,9), V(0.04,1.1,4.8)},
	["Lareira__Calcario"] = {V(-13.9,8,9), V(3.2,16,11)},
	["Lareira__Ferro"] = {V(-14.462,0.67,9), V(1.277,0.9,2.654)},
	["Lareira__Fuligem"] = {V(-14.7,1.85,9), V(1.6,3.7,5.2)},
	["Lenha__Fuligem"] = {V(-14.5,0.61,9.05), V(0.9,0.78,3.314)},
	["Livro__Couro"] = {V(-14.55,2.025,-14.5), V(1.652,0.05,2.12)},
	["Livro__Papel"] = {V(-14.55,2.095,-14.5), V(1.526,0.09,1.963)},
	["Lustre__Chama"] = {V(0.277,11.99,-1.5), V(5.386,0.34,5.656)},
	["Lustre__Chifre"] = {V(0,11.942,-1.5), V(8.911,2.112,8.48)},
	["Lustre__Ferro"] = {V(0.277,13.491,-1.5), V(5.646,5.018,5.916)},
	["Lustre__Ferro.001"] = {V(0,11,-1.5), V(6.002,0.176,6.003)},
	["Lustre__Marfim"] = {V(0.277,11.445,-1.5), V(5.446,0.73,5.716)},
	["Mesa__Ebanizada"] = {V(0,2.86,-1.5), V(3.9,0.08,7.1)},
	["Mesa__Nogueira"] = {V(0,1.575,-1.5), V(3.8,3.15,7)},
	["Mesinha__Nogueira"] = {V(-9.6,1.02,9), V(1.742,2.04,1.716)},
	["Mesinha__VidroMel"] = {V(-9.556,2.44,8.978), V(0.924,0.8,0.668)},
	["Parede_L__DamascoVerde"] = {V(16,8,0), V(1,16.8,42)},
	["Parede_N__DamascoVerde"] = {V(0,8,-21.5), V(33,16.8,1)},
	["Parede_O__DamascoVerde"] = {V(-16,8,0), V(1,16.8,42)},
	["Parede_S__DamascoVerde"] = {V(0,8,21.5), V(33,16.8,1)},
	["Pedestal__Ebanizada"] = {V(11.4,0.075,-16.6), V(5.08,0.15,5.08)},
	["Pedestal__Latao"] = {V(10.768,0.325,-14.792), V(1.133,0.25,0.415)},
	["Pedestal__Nogueira"] = {V(11.4,0.3,-16.6), V(4.825,0.6,4.825)},
	["Piso__Nogueira"] = {V(0,-0.2,0), V(31,0.4,42)},
	["Poltrona_Norte__Capitone"] = {V(-8.419,2.375,5.429), V(3.136,3.85,3.273)},
	["Poltrona_Norte__Ebanizada"] = {V(-8.4,0.225,5.4), V(2.756,0.45,2.871)},
	["Poltrona_Sul__Capitone"] = {V(-8.419,2.375,12.571), V(3.136,3.85,3.273)},
	["Poltrona_Sul__Ebanizada"] = {V(-8.4,0.225,12.6), V(2.756,0.45,2.871)},
	["Porta_L_A__Ebanizada"] = {V(15.988,4.275,-4.27), V(0.737,7.43,2)},
	["Porta_L_A__Latao"] = {V(16,4.25,-5.06), V(0.947,0.16,0.26)},
	["Porta_L_A__Nogueira"] = {V(16.01,4.5,-4.27), V(0.655,8.94,2.41)},
	["Porta_L_A__Talha"] = {V(16.017,4.275,-4.27), V(0.735,7.25,1.82)},
	["Porta_L_B__Ebanizada"] = {V(15.988,4.275,-6.73), V(0.737,7.43,2)},
	["Porta_L_B__Latao"] = {V(16,4.25,-5.94), V(0.947,0.16,0.26)},
	["Porta_L_B__Nogueira"] = {V(16.01,4.5,-6.73), V(0.655,8.94,2.41)},
	["Porta_L_B__Talha"] = {V(16.017,4.275,-6.73), V(0.735,7.25,1.82)},
	["Porta_N_A__Ebanizada"] = {V(1.23,4.275,-21.488), V(2,7.43,0.737)},
	["Porta_N_A__Latao"] = {V(0.44,4.25,-21.5), V(0.26,0.16,0.947)},
	["Porta_N_A__Nogueira"] = {V(1.23,4.5,-21.51), V(2.41,8.94,0.655)},
	["Porta_N_A__Talha"] = {V(1.23,4.275,-21.517), V(1.82,7.25,0.735)},
	["Porta_N_B__Ebanizada"] = {V(-1.23,4.275,-21.488), V(2,7.43,0.737)},
	["Porta_N_B__Latao"] = {V(-0.44,4.25,-21.5), V(0.26,0.16,0.947)},
	["Porta_N_B__Nogueira"] = {V(-1.23,4.5,-21.51), V(2.41,8.94,0.655)},
	["Porta_N_B__Talha"] = {V(-1.23,4.275,-21.517), V(1.82,7.25,0.735)},
	["Porta_O_A__Ebanizada"] = {V(-15.988,4.275,-6.73), V(0.737,7.43,2)},
	["Porta_O_A__Latao"] = {V(-16,4.25,-5.94), V(0.947,0.16,0.26)},
	["Porta_O_A__Nogueira"] = {V(-16.01,4.5,-6.73), V(0.655,8.94,2.41)},
	["Porta_O_A__Talha"] = {V(-16.017,4.275,-6.73), V(0.735,7.25,1.82)},
	["Porta_O_B__Ebanizada"] = {V(-15.988,4.275,-4.27), V(0.737,7.43,2)},
	["Porta_O_B__Latao"] = {V(-16,4.25,-5.06), V(0.947,0.16,0.26)},
	["Porta_O_B__Nogueira"] = {V(-16.01,4.5,-4.27), V(0.655,8.94,2.41)},
	["Porta_O_B__Talha"] = {V(-16.017,4.275,-4.27), V(0.735,7.25,1.82)},
	["Porta_S_A__Ebanizada"] = {V(-1.23,4.275,21.488), V(2,7.43,0.737)},
	["Porta_S_A__Latao"] = {V(-0.44,4.25,21.5), V(0.26,0.16,0.947)},
	["Porta_S_A__Nogueira"] = {V(-1.23,4.5,21.51), V(2.41,8.94,0.655)},
	["Porta_S_A__Talha"] = {V(-1.23,4.275,21.517), V(1.82,7.25,0.735)},
	["Porta_S_B__Ebanizada"] = {V(1.23,4.275,21.488), V(2,7.43,0.737)},
	["Porta_S_B__Latao"] = {V(0.44,4.25,21.5), V(0.26,0.16,0.947)},
	["Porta_S_B__Nogueira"] = {V(1.23,4.5,21.51), V(2.41,8.94,0.655)},
	["Porta_S_B__Talha"] = {V(1.23,4.275,21.517), V(1.82,7.25,0.735)},
	["Presas_Vitrine1__Marfim"] = {V(14.653,6.381,15.2), V(0.754,0.848,0.889)},
	["Presas_Vitrine2__Marfim"] = {V(14.653,6.381,8.6), V(0.754,0.848,0.889)},
	["Quadro_Bosque__Bosque"] = {V(8.2,8.2,20.87), V(4.4,4.4,0.02)},
	["Quadro_Bosque__Ebanizada"] = {V(8.2,8.2,20.95), V(5.24,5.24,0.1)},
	["Quadro_Bosque__Latao"] = {V(8.2,8.2,20.87), V(5.1,5.1,0.26)},
	["Quadro_Paisagem__Ebanizada"] = {V(-8.2,8.1,20.95), V(6.24,5.04,0.1)},
	["Quadro_Paisagem__Latao"] = {V(-8.2,8.1,20.87), V(6.1,4.9,0.26)},
	["Quadro_Paisagem__Paisagem"] = {V(-8.2,8.1,20.87), V(5.4,4.2,0.02)},
	["Redoma__Ebanizada"] = {V(0,3.275,0.4), V(1.9,0.25,1.9)},
	["Redoma__Vidro"] = {V(0,4.425,0.4), V(1.6,2.05,1.6)},
	["Relogio__Ebanizada"] = {V(-13.6,3.79,19.6), V(2.333,7.58,2.333)},
	["Relogio__Latao"] = {V(-13.155,5.375,19.155), V(1.103,4.75,1.103)},
	["Relogio__Marfim"] = {V(-13.126,7,19.126), V(0.948,1.32,0.948)},
	["Relogio__Nogueira"] = {V(-16.269,3.85,22.269), V(7.814,8.9,7.814)},
	["Relogio__Vidro"] = {V(-13.271,4.1,19.271), V(0.615,2.8,0.615)},
	["Sofa__Capitone"] = {V(-4.577,1.765,9), V(2.246,2.73,6.4)},
	["Sofa__Ebanizada"] = {V(-4.575,0.2,9), V(2.09,0.4,6.04)},
	["Tapete__La_bordo"] = {V(0,0.025,-1.5), V(11.2,0.05,16)},
	["Tapete_de_urso__Focinho"] = {V(-8.995,0.43,9), V(0.134,0.154,0.23)},
	["Tapete_de_urso__Garra"] = {V(-11.96,0.11,9), V(3.367,0.037,5.139)},
	["Tapete_de_urso__Marfim"] = {V(-9.169,0.206,9), V(0.172,0.173,0.229)},
	["Tapete_de_urso__OlhoVidro"] = {V(-9.456,0.596,8.999), V(0.102,0.098,0.467)},
	["Tapete_de_urso__PeloUrso"] = {V(-11.589,0.463,8.999), V(5.254,0.878,4.645)},
	["Tapete_de_urso__PlantaBoca"] = {V(-9.5,0.218,9.001), V(0.475,0.145,0.307)},
	["Teto__Ebanizada"] = {V(0,16.2,0), V(31,0.4,42)},
	["Teto__Latao"] = {V(0,15.48,0), V(31,1.04,35.723)},
	["Teto__Nogueira"] = {V(0,15.5,0), V(31,1,42)},
	["Urso__Focinho"] = {V(10.864,7.311,-15.068), V(0.34,0.24,0.231)},
	["Urso__Garra"] = {V(10.633,7.384,-14.352), V(3.329,0.284,1.436)},
	["Urso__Marfim"] = {V(10.888,6.974,-15.156), V(0.366,0.259,0.294)},
	["Urso__OlhoVidro"] = {V(11.038,7.537,-15.566), V(0.769,0.138,0.356)},
	["Urso__PeloUrso"] = {V(10.922,4.201,-15.819), V(4.118,7.421,3.857)},
	["Urso__PlantaBoca"] = {V(11.02,6.988,-15.514), V(0.453,0.251,0.627)},
	["Vitrine_Vitrine1__Ebanizada"] = {V(14.63,1.25,15.2), V(1.7,2.5,5)},
	["Vitrine_Vitrine1__Latao"] = {V(14.293,6.19,15.2), V(1.366,3.72,5.2)},
	["Vitrine_Vitrine1__Nogueira"] = {V(14.505,4.35,15.2), V(1.95,7.9,5.4)},
	["Vitrine_Vitrine1__OuroAntigo"] = {V(14.705,4.755,15.25), V(1.33,3.91,3.907)},
	["Vitrine_Vitrine1__Veludo"] = {V(14.68,5.325,15.2), V(1.6,5.15,4.8)},
	["Vitrine_Vitrine1__Vidro"] = {V(14.615,5.325,15.2), V(1.53,5.05,4.8)},
	["Vitrine_Vitrine2__Ebanizada"] = {V(14.63,1.25,8.6), V(1.7,2.5,5)},
	["Vitrine_Vitrine2__Latao"] = {V(14.446,5.425,8.6), V(1.673,5.25,5.2)},
	["Vitrine_Vitrine2__Nogueira"] = {V(14.505,4.35,8.6), V(1.95,7.9,5.4)},
	["Vitrine_Vitrine2__OuroAntigo"] = {V(14.797,4.755,8.579), V(1.146,3.91,3.764)},
	["Vitrine_Vitrine2__Veludo"] = {V(14.68,5.325,8.6), V(1.6,5.15,4.8)},
	["Vitrine_Vitrine2__Vidro"] = {V(14.615,5.325,8.6), V(1.53,5.05,4.8)},
}
local PORTAS = {
	L = {ponto=V(16.5,0,-5.5), fora=V(1,0,0)},
	N = {ponto=V(0,0,-22), fora=V(0,0,-1)},
	O = {ponto=V(-16.5,0,-5.5), fora=V(-1,0,0)},
	S = {ponto=V(0,0,22), fora=V(0,0,1)},
}
local DOBRADICAS = {
	["Porta_L_A"] = V(16.01,0,-3.045),
	["Porta_L_B"] = V(16.01,0,-7.955),
	["Porta_N_A"] = V(2.455,0,-21.51),
	["Porta_N_B"] = V(-2.455,0,-21.51),
	["Porta_O_A"] = V(-16.01,0,-7.955),
	["Porta_O_B"] = V(-16.01,0,-3.045),
	["Porta_S_A"] = V(-2.455,0,21.51),
	["Porta_S_B"] = V(2.455,0,21.51),
}
local COLISOES = {
	{"COL_Parede_N_1", CF(9.468,8,-21.5,-1,0,0,0,1,0,0,0,-1), V(14.065,17,1)},
	{"COL_Parede_N_2", CF(-9.468,8,-21.5,-1,0,0,0,1,0,0,0,-1), V(14.065,17,1)},
	{"COL_Parede_N_3", CF(0,12.75,-21.5,-1,0,0,0,1,0,0,0,-1), V(4.87,7.5,1)},
	{"COL_Parede_S_1", CF(-9.468,8,21.5,1,0,0,0,1,0,0,0,1), V(14.065,17,1)},
	{"COL_Parede_S_2", CF(9.468,8,21.5,1,0,0,0,1,0,0,0,1), V(14.065,17,1)},
	{"COL_Parede_S_3", CF(0,12.75,21.5,1,0,0,0,1,0,0,0,1), V(4.87,7.5,1)},
	{"COL_Parede_L_1", CF(16,8,8.967,0,0,1,0,1,0,-1,0,0), V(24.065,17,1)},
	{"COL_Parede_L_2", CF(16,8,-14.467,0,0,1,0,1,0,-1,0,0), V(13.065,17,1)},
	{"COL_Parede_L_3", CF(16,12.75,-5.5,0,0,1,0,1,0,-1,0,0), V(4.87,7.5,1)},
	{"COL_Parede_O_1", CF(-16,8,-14.468,0,0,-1,0,1,0,1,0,0), V(13.065,17,1)},
	{"COL_Parede_O_2", CF(-16,8,8.968,0,0,-1,0,1,0,1,0,0), V(24.065,17,1)},
	{"COL_Parede_O_3", CF(-16,12.75,-5.5,0,0,-1,0,1,0,1,0,0), V(4.87,7.5,1)},
	{"COL_Piso", CF(0,-0.5,0,1,0,0,0,1,0,0,0,1), V(33,1,44)},
	{"COL_Teto", CF(0,16.5,0,1,0,0,0,1,0,0,0,1), V(33,1,44)},
	{"COL_Lareira", CF(-14.65,8,9,0,0,-1,0,1,0,1,0,0), V(10,16,1.7)},
	{"COL_Soleira", CF(-13.05,0.11,9,0,0,-1,0,1,0,1,0,0), V(8.6,0.22,1.5)},
	{"COL_Poltrona_Sul", CF(-8.4,1.2,12.6,0.548,0,0.837,0,1,0,-0.837,0,0.548), V(2.6,2.4,2.2)},
	{"COL_Poltrona_Norte", CF(-8.4,1.2,5.4,-0.548,0,0.837,0,1,0,-0.837,0,-0.548), V(2.6,2.4,2.2)},
	{"COL_Mesinha", CF(-9.6,1,9,1,0,0,0,1,0,0,0,1), V(1.7,2,1.7)},
	{"COL_Sofa", CF(-4.6,1.3,9,0,0,1,0,1,0,-1,0,0), V(6.4,2.6,2.4)},
	{"COL_Relogio", CF(-13.6,4.2,19.6,0.707,0,-0.707,0,1,0,0.707,0,0.707), V(2.1,8.4,1.4)},
	{"COL_Vitrine_Vitrine1", CF(14.63,4.15,15.2,0,0,1,0,1,0,-1,0,0), V(5.3,8.3,1.9)},
	{"COL_Vitrine_Vitrine2", CF(14.63,4.15,8.6,0,0,1,0,1,0,-1,0,0), V(5.3,8.3,1.9)},
	{"COL_Mesa", CF(0,1.58,-1.5,1,0,0,0,1,0,0,0,1), V(3.9,3.15,7.1)},
	{"COL_Bau", CF(-14.53,1,-14.5,0,0,-1,0,1,0,1,0,0), V(4.2,2,1.9)},
	{"COL_Urso", CF(11.4,4.4,-16.6,-0.944,0,0.33,0,1,0,-0.33,0,-0.944), V(3.9,8.8,3.9)},
	{"COL_Castical_de_pe", CF(8.2,2.4,-19.4,1,0,0,0,1,0,0,0,1), V(1,4.8,1)},
}
local LUZES = {
	{nome="Fogo_da_lareira", tipo="Point", pos=V(-13.1,1.6,9), dir=nil, cor=C3(255,122,46), brilho=1.3, alcance=26, sombra=true, angulo=0},
	{nome="Vitrine_Vitrine1", tipo="Point", pos=V(14.48,7.4,15.2), dir=nil, cor=C3(255,209,140), brilho=0.35, alcance=6, sombra=false, angulo=0},
	{nome="Vitrine_Vitrine2", tipo="Point", pos=V(14.48,7.4,8.6), dir=nil, cor=C3(255,209,140), brilho=0.35, alcance=6, sombra=false, angulo=0},
	{nome="Candelabro_da_mesa", tipo="Point", pos=V(-0.9,5.45,-4.25), dir=nil, cor=C3(255,158,82), brilho=0.45, alcance=12, sombra=true, angulo=0},
	{nome="Lustre_de_galhadas", tipo="Point", pos=V(0,11.2,-1.5), dir=nil, cor=C3(255,168,92), brilho=0.6, alcance=24, sombra=true, angulo=0},
	{nome="Arandela_Sul_O", tipo="Point", pos=V(-3.9,8.15,20.1), dir=nil, cor=C3(255,153,76), brilho=0.35, alcance=11, sombra=false, angulo=0},
	{nome="Arandela_Sul_L", tipo="Point", pos=V(3.9,8.15,20.1), dir=nil, cor=C3(255,153,76), brilho=0.35, alcance=11, sombra=false, angulo=0},
	{nome="Arandela_Norte_O", tipo="Point", pos=V(-3.9,8.15,-20.1), dir=nil, cor=C3(255,153,76), brilho=0.35, alcance=11, sombra=false, angulo=0},
	{nome="Arandela_Norte_L", tipo="Point", pos=V(3.9,8.15,-20.1), dir=nil, cor=C3(255,153,76), brilho=0.35, alcance=11, sombra=false, angulo=0},
	{nome="Arandela_Leste", tipo="Point", pos=V(14.6,8.15,12), dir=nil, cor=C3(255,153,76), brilho=0.35, alcance=11, sombra=false, angulo=0},
	{nome="Arandela_Oeste", tipo="Point", pos=V(-14.6,8.15,-10), dir=nil, cor=C3(255,153,76), brilho=0.35, alcance=11, sombra=false, angulo=0},
	{nome="Castical_do_urso", tipo="Point", pos=V(7.8,5.6,-18.8), dir=nil, cor=C3(255,153,76), brilho=0.5, alcance=13, sombra=true, angulo=0},
}
local PONTOS = {
	{nome="Dado_Vitrine1_1", pos=V(14.48,1.42,16.39), tipo="dado", movel="Vitrine1"},
	{nome="Dado_Vitrine1_2", pos=V(14.48,1.42,14.01), tipo="dado", movel="Vitrine1"},
	{nome="Dado_Vitrine2_1", pos=V(14.48,1.42,9.79), tipo="dado", movel="Vitrine2"},
	{nome="Dado_Vitrine2_2", pos=V(14.48,1.42,7.41), tipo="dado", movel="Vitrine2"},
	{nome="Totem_Canto_sudeste", pos=V(13.85,0,19.2), tipo="totem"},
	{nome="Dado_Mesa_1", pos=V(0.9,2.34,-0.1), tipo="dado", movel="Mesa"},
	{nome="Dado_Mesa_2", pos=V(0.9,2.34,-2.9), tipo="dado", movel="Mesa"},
	{nome="Totem_Mesa_central", pos=V(0,3.16,-1.85), tipo="totem", giro=90},
	{nome="Totem_Atras_do_urso", pos=V(13.9,0,-19.5), tipo="totem"},
	{nome="Totem_Atras_do_sofa", pos=V(-2.15,0,9), tipo="totem", giro=90},
}
local MOVEIS = {
	{id="Vitrine1", rotulo="Gaveta da vitrine", interior={CF(14.63,1.9,15.2,1,0,0,0,1,0,0,0,1), V(1.4,1,4.7)}, partes={
		{grupo="Abre_Vitrine1_Gaveta1", tipo="gaveta", curso=V(-1.105,0,0), leva={V(14.48,1.9,16.39), V(1.3,1,1.92)}},
		{grupo="Abre_Vitrine1_Gaveta2", tipo="gaveta", curso=V(-1.105,0,0), leva={V(14.48,1.9,14.01), V(1.3,1,1.92)}},
	}},
	{id="Vitrine2", rotulo="Gaveta da vitrine", interior={CF(14.63,1.9,8.6,1,0,0,0,1,0,0,0,1), V(1.4,1,4.7)}, partes={
		{grupo="Abre_Vitrine2_Gaveta1", tipo="gaveta", curso=V(-1.105,0,0), leva={V(14.48,1.9,9.79), V(1.3,1,1.92)}},
		{grupo="Abre_Vitrine2_Gaveta2", tipo="gaveta", curso=V(-1.105,0,0), leva={V(14.48,1.9,7.41), V(1.3,1,1.92)}},
	}},
	{id="Mesa", rotulo="Gaveta da mesa", interior={CF(0.9,2.5,-1.5,1,0,0,0,1,0,0,0,1), V(1.3,0.45,5.2)}, partes={
		{grupo="Abre_Mesa_Gaveta1", tipo="gaveta", curso=V(1.1,0,0), leva={V(0.9,2.5,-0.1), V(1.3,0.3,2.1)}},
		{grupo="Abre_Mesa_Gaveta2", tipo="gaveta", curso=V(1.1,0,0), leva={V(0.9,2.5,-2.9), V(1.3,0.3,2.1)}},
	}},
}

-- ================================================================== utilitarios
local avisos, linhas = {}, {}
local function info(...) table.insert(linhas, table.concat({ ... }, " ")) end
local function aviso(...) table.insert(avisos, table.concat({ ... }, " ")) end
local recording
pcall(function() recording = ChangeHistoryService:TryBeginRecording("Invokyr instalar Sala de Trofeus") end)

local function pasta(pai, nome, classe)
	local f = pai:FindFirstChild(nome)
	if not f then f = Instance.new(classe or "Folder"); f.Name = nome; f.Parent = pai end
	return f
end
local function novo(pai, nome, classe)
	local f = Instance.new(classe or "Folder"); f.Name = nome; f.Parent = pai
	return f
end
local function invisivel(pai, nome, cf, tam, solido)
	local p = Instance.new("Part")
	p.Name = nome; p.Size = tam; p.CFrame = cf
	p.Anchored = true; p.CanCollide = solido; p.CanQuery = solido; p.CanTouch = false; p.CastShadow = false
	p.Material = Enum.Material.SmoothPlastic; p.Color = C3(255, 60, 60)
	p.Transparency = (solido and CONFIG.MOSTRAR_COLISOES) and 0.6 or 1
	p.Parent = pai
	return p
end

local raiz = workspace:FindFirstChild("Invokyr")
if not raiz then error("[Invokyr] Nao achei Workspace > Invokyr. Este place nao e o do jogo?") end
local backup = pasta(ServerStorage, "Invokyr_Backup")
local biblioteca = pasta(ServerStorage, "Invokyr_Salas")
local salasMapa = pasta(pasta(raiz, "Mansao"), "Salas")

-- ================================================================== 1. achar a importacao
local function chave(s) return (string.gsub(string.lower(s), "[^a-z0-9]", "")) end
local function ehSala(m)
	if not m:IsA("Model") or m:GetAttribute("PecaInvokyr") then return false end
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("MeshPart") and (chave(d.Name) == "pedestalnogueira" or string.gsub(chave(d.Parent.Name), "node$", "") == "pedestalnogueira") then return true end
	end
	return false
end
local importado
local sel = Selection:Get()
if #sel == 1 and ehSala(sel[1]) then importado = sel[1] end
if not importado then
	for _, m in ipairs(workspace:GetChildren()) do
		if ehSala(m) then importado = m end
	end
end
if not importado then
	error("[Invokyr] Nao achei a Sala de Trofeus importada. Importe o SalaDeTrofeus.glb (Home > Import 3D) e rode de novo.")
end

local indice = {}
for _, p in ipairs(importado:GetDescendants()) do
	if p:IsA("MeshPart") then
		indice[chave(p.Name)] = p
		local pai = string.gsub(chave(p.Parent.Name), "node$", "")
		if pai ~= "" and not indice[pai] then indice[pai] = p end
	end
end

-- referencia: o piso (meio da sala) e o bau (canto) dao posicao e direcao da importacao
local piso = indice[chave("Piso__Nogueira")]
local ref = indice[chave("Pedestal__Nogueira")]
if not (piso and ref) then error("[Invokyr] A importacao nao tem o piso ou o pedestal do urso. Importe todas as malhas, sem unir.") end
local ePiso, eBan = PECAS["Piso__Nogueira"], PECAS["Pedestal__Nogueira"]
if math.abs(piso.Size.X - ePiso[2].X) > 0.3 or math.abs(piso.Size.Z - ePiso[2].Z) > 0.3 then
	error(("[Invokyr] O piso veio com %.2f x %.2f (esperado %.2f x %.2f). Importe com Scale Unit = Stud e Scale = 1.")
		:format(piso.Size.X, piso.Size.Z, ePiso[2].X, ePiso[2].Z))
end
local esp = eBan[1] - ePiso[1]
local obs = ref.Position - piso.Position
local giro = math.atan2(obs.X, obs.Z) - math.atan2(esp.X, esp.Z)
local origem = CFrame.new(piso.Position) * CFrame.Angles(0, giro, 0) * CFrame.new(-ePiso[1])

-- ================================================================== 2. montar a sala (na origem do mundo)
local sala = Instance.new("Model")
sala.Name = "SalaDeTrofeus"
sala:SetAttribute("PecaInvokyr", true)
sala:SetAttribute("CelulasX", CELULAS[1])
sala:SetAttribute("CelulasZ", CELULAS[2])
sala:SetAttribute("Tipo", "Comum")
sala:SetAttribute("Escuridao", 1)   -- 0 = luz geral normal, 1 = so as luzes da sala (como no Blender)
sala:SetAttribute("Exposicao", -0.6)
sala:SetAttribute("Altura", 17)
local visual = novo(sala, "Visual")
local origemPart = invisivel(sala, "Origem", CFrame.identity, Vector3.one * 0.15, false)
sala.PrimaryPart = origemPart

local portas = novo(sala, "Portas")
local folhas = {}
for lado, d in pairs(PORTAS) do
	local f = novo(portas, lado)
	novo(f, "Fecho")
	for _, ab in ipairs({ "A", "B" }) do
		local leaf = novo(f, ab, "Model")
		local h = DOBRADICAS["Porta_" .. lado .. "_" .. ab]
		local eixo = invisivel(leaf, "Eixo", CFrame.lookAt(h, h + d.fora), Vector3.one * 0.1, false)
		leaf.PrimaryPart = eixo
		leaf:SetAttribute("Fechada", eixo.CFrame)
		folhas[lado .. ab] = leaf
	end
end
local moveis = novo(sala, "Moveis")
local grupos = {}
for _, m in ipairs(MOVEIS) do
	local mm = novo(moveis, "Movel_" .. m.id, "Model")
	mm:SetAttribute("Rotulo", m.rotulo)
	mm:SetAttribute("Relativo", true)
	mm:SetAttribute("InteriorCF", m.interior[1])
	mm:SetAttribute("InteriorTam", m.interior[2])
	for _, pa in ipairs(m.partes) do
		local g = novo(mm, pa.grupo, "Model")
		g:SetAttribute("Tipo", pa.tipo)
		g:SetAttribute("Movel", m.id)
		g:SetAttribute("Relativo", true)
		g:SetAttribute("Aberto", false)
		if pa.tipo == "giro" then
			g:SetAttribute("Pivo", pa.pivo); g:SetAttribute("Eixo", pa.eixo.Unit); g:SetAttribute("Angulo", pa.angulo)
		else
			g:SetAttribute("Curso", pa.curso); g:SetAttribute("LevaCF", CFrame.new(pa.leva[1])); g:SetAttribute("LevaTam", pa.leva[2])
		end
		grupos[pa.grupo] = { modelo = g, rotulo = m.rotulo }
	end
end

local faltam, desvio, pior = {}, 0, 0
local NEON = { Chama = C3(255, 150, 60), Brasa = C3(200, 60, 20), OlhoVermelho = C3(255, 30, 20) }
for nome, d in pairs(PECAS) do
	local src = indice[chave(nome)]
	if not src then
		table.insert(faltam, nome)
	else
		local p = src:Clone()
		p.Name = nome
		p.CFrame = origem:ToObjectSpace(src.CFrame)
		local erro = (p.Position - d[1]).Magnitude
		if erro > 0.05 then desvio += 1; pior = math.max(pior, erro) end
		p.Anchored = true; p.CanCollide = false; p.CanQuery = false; p.CanTouch = false
		local mat = string.match(nome, "__(.+)$")
		if NEON[mat] then
			local sa = p:FindFirstChildOfClass("SurfaceAppearance")
			if sa then sa:Destroy() end   -- o Roblox nao faz textura brilhar; a peca vira Neon
			p.TextureID = ""; p.Material = Enum.Material.Neon; p.CastShadow = false
			p.Color = NEON[mat]
		elseif mat == "Vidro" then
			local sa = p:FindFirstChildOfClass("SurfaceAppearance")
			if sa then sa:Destroy() end
			p.TextureID = ""; p.Material = Enum.Material.Glass; p.Color = C3(205, 220, 225)
			p.Transparency = 0.72; p.Reflectance = 0.08; p.CastShadow = false
		end
		local lado, ab = string.match(nome, "^Porta_([NSLO])_([AB])__")
		local fecho = string.match(nome, "^Fecho_([NSLO])__")
		local grupo = string.match(nome, "^(Abre_.+)__")
		if lado then p.Parent = folhas[lado .. ab]
		elseif fecho then p.Parent = portas[fecho].Fecho
		elseif grupo and grupos[grupo] then p.CanQuery = true; p.Parent = grupos[grupo].modelo
		else p.Parent = visual end
	end
end
if #faltam > 0 then
	table.sort(faltam)
	aviso(#faltam .. " pecas nao vieram na importacao (ex.: " .. faltam[1] .. "). Importe todas as malhas, sem unir.")
end
if desvio > 0 then
	aviso(("%d pecas ficaram fora do lugar esperado (pior: %.2f studs). Mande print disso."):format(desvio, pior))
end

-- colisao das portas e encaixes (padrao da Bailarina)
local encaixes = novo(sala, "Encaixes")
local ancora = invisivel(encaixes, "AncoraEncaixes", CFrame.identity, Vector3.one * 0.1, false)
for lado, d in pairs(PORTAS) do
	local a = Instance.new("Attachment")
	a.Name = "Encaixe_" .. lado
	a.CFrame = CFrame.lookAt(d.ponto, d.ponto + d.fora)
	a.Parent = ancora
	local frame = CFrame.lookAt(d.ponto, d.ponto + d.fora)
	invisivel(portas[lado].Fecho, "BatenteColisao", frame * CFrame.new(0, 4.5, 0.5), V(4.87, 9, 0.8), true)
	for _, ab in ipairs({ "A", "B" }) do
		local leaf = folhas[lado .. ab]
		local h = leaf.PrimaryPart.Position
		local lateral = d.ponto - h
		lateral = Vector3.new(lateral.X, 0, lateral.Z)
		lateral = lateral - d.fora * lateral:Dot(d.fora)
		local meio = h + lateral.Unit * 1.225 + Vector3.new(0, 4.5, 0)
		invisivel(leaf, "FolhaColisao", CFrame.lookAt(meio, meio + d.fora), V(2.41, 8.94, 0.655), true)
	end
end

-- colisao da sala
local col = novo(sala, "Colisao")
for _, c in ipairs(COLISOES) do invisivel(col, c[1], c[2], c[3], true) end
-- luzes (como no Salao da Bailarina: cada vela/lampada com a sua luz e sombra; reflexos sem sombra)
local luzes = novo(sala, "Luzes")
for _, l in ipairs(LUZES) do
	local a = invisivel(luzes, l.nome, CFrame.new(l.pos), Vector3.one * 0.1, false)
	local s
	if l.tipo == "Spot" then
		a.CFrame = CFrame.lookAt(l.pos, l.pos + l.dir)
		s = Instance.new("SpotLight"); s.Face = Enum.NormalId.Front; s.Angle = l.angulo
	else
		s = Instance.new("PointLight")
	end
	s.Color = l.cor; s.Brightness = l.brilho; s.Range = l.alcance; s.Shadows = l.sombra; s.Enabled = l.brilho > 0
	s.Parent = a
end

-- esconderijos
local esc = novo(sala, "Esconderijos")
local nTotem, nDado = 0, 0
for _, pt in ipairs(PONTOS) do
	local p = invisivel(esc, pt.nome, CFrame.new(pt.pos) * CFrame.Angles(0, math.rad(pt.giro or 0), 0),
		pt.tipo == "totem" and V(2.2, 0.1, 2.1) or V(1, 0.1, 1), false)
	p.Material = Enum.Material.Neon
	p.Color = pt.tipo == "totem" and C3(120, 255, 170) or C3(110, 170, 255)
	p.Transparency = CONFIG.MOSTRAR_ESCONDERIJOS and 0.4 or 1
	p:SetAttribute("TipoEsconderijo", pt.tipo)
	if pt.movel then p:SetAttribute("Movel", pt.movel) end
	if pt.deitado then p:SetAttribute("Deitado", true) end
	CollectionService:AddTag(p, pt.tipo == "totem" and "Invokyr_Esconderijo" or "Invokyr_EsconderijoDado")
	if pt.tipo == "totem" then nTotem += 1 else nDado += 1 end
end

-- moveis: puxador com o prompt, colisao que acompanha a peca
for nomeGrupo, gr in pairs(grupos) do
	local g = gr.modelo
	local qtd = 0
	for _, x in ipairs(g:GetChildren()) do if x:IsA("MeshPart") then qtd += 1 end end
	if qtd == 0 then aviso("Movel sem pecas: " .. nomeGrupo) end
	local cf = g:GetBoundingBox()
	local px = invisivel(g, "Puxador", cf, Vector3.one * 0.4, false)
	local pr = Instance.new("ProximityPrompt")
	pr.Name = "Abrir"; pr.ActionText = "Abrir"; pr.ObjectText = gr.rotulo
	pr.KeyboardKeyCode = Enum.KeyCode.E; pr.HoldDuration = 0; pr.MaxActivationDistance = 7
	pr.RequiresLineOfSight = false
	pr.Parent = px
	CollectionService:AddTag(g, "Invokyr_Abre")
end

-- configurador de portas (o mesmo do Salao da Bailarina)
local config = novo(sala, "ConfigurarPortas", "ModuleScript")
config.Source = [==[
-- require(sala.ConfigurarPortas)(sala, {N=100,S=0})
-- Um angulo (0 a 100) habilita a porta; um lado omitido recebe o painel.
return function(room,angles)
    local function show(parent,on)
        for _,p in ipairs(parent:GetDescendants()) do
            if p:IsA("MeshPart") then p.Transparency=on and 0 or 1
            elseif p:IsA("BasePart") and p.Name:match("Colisao$") then
                p.CanCollide=on
                p.CanQuery=on
            end
        end
    end
    for _,side in ipairs(room.Portas:GetChildren()) do
        local angle=angles[side.Name]
        local active=type(angle)=="number"
        show(side.Fecho,not active)
        for _,label in ipairs({"A","B"}) do
            local leaf=side[label]
            show(leaf,active)
            local turn=active and math.clamp(angle,0,100) or 0
            leaf:PivotTo(room:GetPivot()*leaf:GetAttribute("Fechada")*CFrame.Angles(0,math.rad(label=="A" and -turn or turn),0))
        end
    end
end
]==]
local configurar = require(config)
configurar(sala, {})

-- ================================================================== 3. scripts que a sala usa (ja instalados antes)
if not ServerScriptService:FindFirstChild("Invokyr_Moveis") then
	aviso("Nao achei o Invokyr_Moveis em ServerScriptService: as gavetas nao vao abrir. Rode de novo o Script 18 (Adega) para instala-lo.")
end
local sps = game:GetService("StarterPlayer"):FindFirstChild("StarterPlayerScripts")
if not (sps and sps:FindFirstChild("Invokyr_Escuridao")) then
	aviso("Nao achei o Invokyr_Escuridao em StarterPlayerScripts: a sala nao vai ficar escura. Rode de novo o Script 16 ou 18 para instala-lo.")
end

-- ================================================================== 4. guardar, previa e limpeza
local carimbo = os.date("%Y%m%d_%H%M%S")
if backup:FindFirstChild("SalaDeTrofeus_" .. carimbo) then carimbo ..= "_" .. math.random(100, 999) end
local antiga = biblioteca:FindFirstChild("SalaDeTrofeus")
local previaAntiga = salasMapa:FindFirstChild("Previa_SalaDeTrofeus") or workspace:FindFirstChild("Previa_SalaDeTrofeus")
local historico
if antiga or previaAntiga then
	historico = novo(backup, "SalaDeTrofeus_" .. carimbo)
	if antiga then antiga.Parent = historico end
	if previaAntiga then previaAntiga.Parent = historico end
end
sala.Parent = biblioteca

local previa = sala:Clone()
previa.Name = "Previa_SalaDeTrofeus"
if not CONFIG.PREVIA_COM_ESCONDERIJOS then
	for _, p in ipairs(previa.Esconderijos:GetChildren()) do
		CollectionService:RemoveTag(p, "Invokyr_Esconderijo")
		CollectionService:RemoveTag(p, "Invokyr_EsconderijoDado")
	end
end
previa:PivotTo(CFrame.new(CONFIG.PREVIA))
require(previa.ConfigurarPortas)(previa, CONFIG.PREVIA_PORTAS)
for lado, ang in pairs(CONFIG.PREVIA_PORTAS) do
	local d = PORTAS[lado]
	if d and ang > 0 then
		local patamar = invisivel(previa, "PatamarDeTeste_" .. lado, previa:GetPivot() * CFrame.lookAt(d.ponto, d.ponto + d.fora) * CFrame.new(0, -0.4, -6), V(11, 0.8, 12), true)
		patamar.Transparency = 0; patamar.Material = Enum.Material.Slate; patamar.Color = C3(48, 43, 44)
	end
end
-- a previa nao pode cair em cima de outra sala de teste
local cfP, tamP = previa:GetBoundingBox()
for _, outra in ipairs(salasMapa:GetChildren()) do
	if outra:IsA("Model") and outra ~= previa then
		local ok, cfO, tamO = pcall(function() return outra:GetBoundingBox() end)
		if ok and tamO.Magnitude > 0 then
			local d = cfP.Position - cfO.Position
			if math.abs(d.X) < (tamP.X + tamO.X) / 2 and math.abs(d.Z) < (tamP.Z + tamO.Z) / 2 and math.abs(d.Y) < (tamP.Y + tamO.Y) / 2 then
				aviso("A previa encosta em " .. outra.Name .. ". Mude CONFIG.PREVIA e rode de novo.")
			end
		end
	end
end
previa.Parent = salasMapa

importado.Name = "SalaDeTrofeus_importacao_" .. carimbo
importado.Parent = historico or novo(backup, "SalaDeTrofeus_" .. carimbo)

-- ================================================================== relatorio
local nVis = 0
for _, p in ipairs(sala:GetDescendants()) do if p:IsA("MeshPart") then nVis += 1 end end
info(("SalaDeTrofeus guardada em ServerStorage > Invokyr_Salas | pecas: %d de %d"):format(nVis, 253))
local nPartes = 0
for _ in pairs(grupos) do nPartes += 1 end
info(("Gavetas que abrem: %d em %d moveis | esconderijos: %d de totem, %d de dado"):format(nPartes, #MOVEIS, nTotem, nDado))
info("Previa em Workspace > Invokyr > Mansao > Salas > Previa_SalaDeTrofeus, em " .. tostring(CONFIG.PREVIA))
Selection:Set({ previa })
pcall(function()
	workspace.CurrentCamera.CFrame = previa:GetPivot() * CFrame.lookAt(V(1.5, 5.8, 19.6), V(-1, 5, -8))
end)
if recording then pcall(function() ChangeHistoryService:FinishRecording(recording, Enum.FinishRecordingOperation.Commit) end) end
print("========== INVOKYR 23: SALA DE TROFEUS ==========")
for _, l in ipairs(linhas) do print("  " .. l) end
if #avisos == 0 then print("  Sem avisos.") else for _, a in ipairs(avisos) do warn("  AVISO: " .. a) end end
print("Para andar na sala: Test > setinha do Play > Play Here (a camera ja esta dentro da previa).")
