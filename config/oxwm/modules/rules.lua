-- Floating position for all floating windows/dialogs
oxwm.set_floating_position("center")

-- Setup snap distance in the screen edges
oxwm.set_snap_distance(8)

-- Window Rules
oxwm.rule.add({ instance = "gimp", floating = true })
oxwm.rule.add({ class = "pcmanfm", floating = true })
oxwm.rule.add({ class = "Zenity", floating = true })
oxwm.rule.add({ Title = "Picture-in-Picture", floating = true })
oxwm.rule.add({ instance = "zenity", floating = true })
