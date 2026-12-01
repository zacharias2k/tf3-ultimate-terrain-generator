function data()
return {
	name = _("Alpine Rock Dark (scale 2)"),
	icon = "utg_rock_dark_b.tga",
	detailColorTexture = "ultimate_terrain_generator::/terrain/materials/utg_rock_dark/tex/utg_rock_dark_alb.dds",
	detailMetalGlossAoHTexture = "ultimate_terrain_generator::/terrain/materials/utg_rock_dark/tex/utg_rock_dark_mgah.dds",
	detailNormalTexture = "ultimate_terrain_generator::/terrain/materials/utg_rock_dark/tex/utg_rock_dark_nrm.dds",
	overlayTexture = "ultimate_terrain_generator::/terrain/materials/utg_rock_light/tex/utg_rock_overlay.dds",
	desc = _("Paint the ground with the materials brush."),
	detailSize = 1 / 55,
	overlaySize = 0.000667,
	overlayStrength = 0.25,
	categories = {"rock"},
	order = 156,
	categoryList = {
		categories = { "temperate.clima" }
	},
}
end
