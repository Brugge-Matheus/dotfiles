-- Vira o app "Ghostty Nova Janela" em ~/Applications (feito pelo install.sh). O Raycast, o Spotlight e o Dock so ativam
-- um programa que ja esta aberto; este pede uma janela nova. Ela e criada ANTES do activate: ativar primeiro levaria ao
-- workspace da janela antiga, e a nova abriria la.
if application id "com.mitchellh.ghostty" is running then
	tell application id "com.mitchellh.ghostty"
		new window
		activate
	end tell
else
	tell application id "com.mitchellh.ghostty" to activate
end if
