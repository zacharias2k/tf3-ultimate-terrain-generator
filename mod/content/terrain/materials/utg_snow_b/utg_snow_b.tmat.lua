function data()
return {
	name = _("Alpine wind-packed snow B (Snow008A mirrored, ambientCG CC0)"),

	icon = "utg_snow_b.tga",
	previewIcon = "utg_snow_b.tga",
	detailColorTexture = "ultimate_terrain_generator::/terrain/materials/utg_snow_b/tex/utg_snow_b_alb.dds",
	detailMetalGlossAoHTexture = "ultimate_terrain_generator::/terrain/materials/utg_snow_b/tex/utg_snow_b_mgah.dds",
	detailNormalTexture = "ultimate_terrain_generator::/terrain/materials/utg_snow_b/tex/utg_snow_b_nrm.dds",
	overlayTexture = "::/terrain/materials/shared/tex/overlay_0.dds",
	desc = _("Paint the ground with the materials brush."),

	detailSize = 1 / 83,
	overlaySize = 0.0015,
	overlayStrength = 0.3,

	categories = {"misc"},
	order = 801,
	categoryList = {
		categories = { "temperate.clima" }
	},
}
end
