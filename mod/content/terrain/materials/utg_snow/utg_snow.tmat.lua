function data()
return {
	name = _("Alpine wind-packed snow (Snow008A, ambientCG CC0)"),

	icon = "utg_snow.tga",
	previewIcon = "utg_snow.tga",
	detailColorTexture = "ultimate_terrain_generator::/terrain/materials/utg_snow/tex/utg_snow_alb.dds",
	detailMetalGlossAoHTexture = "ultimate_terrain_generator::/terrain/materials/utg_snow/tex/utg_snow_mgah.dds",
	detailNormalTexture = "ultimate_terrain_generator::/terrain/materials/utg_snow/tex/utg_snow_nrm.dds",
	overlayTexture = "::/terrain/materials/shared/tex/overlay_0.dds",
	desc = _("Paint the ground with the materials brush."),

	detailSize = 1 / 48,
	overlaySize = 0.0015,
	overlayStrength = 0.15,

	categories = {"misc"},
	order = 801,
	categoryList = {
		categories = { "temperate.clima" }
	},
}
end
