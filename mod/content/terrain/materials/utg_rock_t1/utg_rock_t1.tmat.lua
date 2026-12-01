function data()
return {
	name = _("Alpine rock test 1 (Rock030, ambientCG CC0)"),

	icon = "utg_rock_t1.tga",
	previewIcon = "utg_rock_t1.tga",
	detailColorTexture = "ultimate_terrain_generator::/terrain/materials/utg_rock_t1/tex/utg_rock_t1_alb.dds",
	detailMetalGlossAoHTexture = "ultimate_terrain_generator::/terrain/materials/utg_rock_t1/tex/utg_rock_t1_mgah.dds",
	detailNormalTexture = "ultimate_terrain_generator::/terrain/materials/utg_rock_t1/tex/utg_rock_t1_nrm.dds",
	overlayTexture = "ultimate_terrain_generator::/terrain/materials/utg_rock_light/tex/utg_rock_overlay.dds",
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
