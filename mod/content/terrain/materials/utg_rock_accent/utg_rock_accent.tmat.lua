function data()
return {
	name = _("Alpine rock accents (Rock030, ambientCG CC0)"),

	icon = "utg_rock_accent.tga",
	previewIcon = "utg_rock_accent.tga",
	detailColorTexture = "ultimate_terrain_generator::/terrain/materials/utg_rock_accent/tex/utg_rock_accent_alb.dds",
	detailMetalGlossAoHTexture = "ultimate_terrain_generator::/terrain/materials/utg_rock_accent/tex/utg_rock_accent_mgah.dds",
	detailNormalTexture = "ultimate_terrain_generator::/terrain/materials/utg_rock_accent/tex/utg_rock_accent_nrm.dds",
	overlayTexture = "ultimate_terrain_generator::/terrain/materials/utg_rock_overlay/utg_rock_overlay.dds",
	desc = _("Paint the ground with the materials brush."),

	detailSize = 1 / 128,
	overlaySize = 0.000667,
	overlayStrength = 0.25,

	categories = {"rock"},
	order = 170,
	categoryList = {
		categories = { "temperate.clima" }
	},
}
end
