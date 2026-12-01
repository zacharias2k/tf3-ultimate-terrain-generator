function data()
return { 
		nodeTree = "utg_alpine_gen.tree",
		climate = "::/climates/utg_alpine/utg_alpine.clima",
		desc = { 
			cargoTypeSet = { 
				cargoClassesExcluded = { },
				cargoClassesIncluded = { },
				cargoTypesExcluded = { },
				cargoTypesIncluded = { },
			},
			name = _("Temperate (Alpine rock)"),
		},
		editorOnly = false,
		order = 0,
		params = {
			{ 
				
				defaultIndex = 3,
				images = { },
				key = "oceans",
				name = _("Lakes"),
				tags = { },
				tooltip = _("Adjust the number of lakes on the map."),
				uiType = "Slider",
				valueIndices = { },
				values = {
					_("Sparse"),
					_("Scattered"),
					_("Medium"),
					_("Dense"),
					_("Packed"),
				},
				yearFrom = 0,
				yearTo = 0,
			},
			{ 
				
				defaultIndex = 3,
				images = { },
				key = "water",
				name = _("Rivers"),
				tags = { },
				tooltip = _("Adjust the number of rivers on the map."),
				uiType = "Slider",
				valueIndices = { },
				values = {
					_("Sparse"),
					_("Scattered"),
					_("Medium"),
					_("Dense"),
					_("Packed"),
				},
				yearFrom = 0,
				yearTo = 0,
			},
			{ 
				
				defaultIndex = 3,
				images = { },
				key = "mountains",
				name = _("Mountains"),
				tags = { },
				tooltip = _("Adjust the number and height of mountains on the map."),
				uiType = "Slider",
				valueIndices = { },
				values = {
					_("Sparse"),
					_("Scattered"),
					_("Medium"),
					_("Dense"),
					_("Packed"),
				},
				yearFrom = 0,
				yearTo = 0,
			},
		},
		previewSeed = "yQKiK",
		updateScript = { 
			fileName = "",
			params = { },
		},
	}
end
