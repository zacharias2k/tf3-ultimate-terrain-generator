function data()
return {
	name = _("Alpine Rock Light"),
	icon = "utg_rock_light.tga",
	detailColorTexture = "tex/utg_rock_light_alb.dds",
	detailMetalGlossAoHTexture = "::/terrain/materials/clf_rck_01/tex/clf_rck_01_mgah.dds",
	detailNormalTexture = "::/terrain/materials/clf_rck_01/tex/clf_rck_01_nrm.dds",
	overlayTexture = "::/terrain/materials/shared/tex/overlay_0.dds",
	desc = _("Paint the ground with the materials brush."),
	detailSize = 1 / 45,
	overlaySize = 0.002,
	overlayStrength = 0.45,
	categories = {"rock"},
	order = 156,
	categoryList = {
		categories = { "temperate.clima" }
	},
}
end
