extends Node3D
## The open area east of the door: stone paving, two shops and the composite play facility.
##
## Self-contained on purpose. It owns its meshes, its materials and its colliders, exposes one
## `build()` entry point, and knows nothing about main.gd — so it can be instantiated and
## measured on its own, which the previous in-main.gd version never could be.
##
## Local origin is the centre of the block; main.gd positions this node so the whole area lands
## where the garden leaves off.

## The passage floor is authored with its top at y 0.0. Everything here sits on that same
## plane. It used to be 0.9, which put a 90 cm invisible step at the end of the corridor.
const FLOOR_Y := 0.0
const BLOCK := Vector4(35.8, 74.0, -66.4, -43.6)   # x0, x1, z0, z1 in local terms

const WALL := "4c443b"
const TRIM := "2b251f"
const WOOD := "6b4a30"
const TOPC := "7d5738"
const DARKW := "4a3220"
const FRAME := "3a322a"
const GLASS := "7f939a"
const PLASTER := "3a332c"
const BAR := "4e3a2c"
const RUST1 := "7a4a30"
const RUST2 := "66402a"
const BRICK := "8a5a4a"
const RUBBLE := "7d5142"

const FOOD := [
	"bar_choc", "bar_choc_2", "bar_granola", "biscuit_tin", "body_lores_geo", "bread",
	"bread_lemonloaf", "burger_cooked", "burger_raw", "butter", "can", "can_001", "can_002",
	"cansmall", "cereal", "cereal_001", "chicken_cooked", "chicken_raw", "crackers", "egg",
	"egg_carton", "fish_cooked", "fish_raw", "meal_container", "meatbox_beef", "meatbox_chicken",
	"meatbox_fish", "meatbox_pork", "milk", "onion_bag", "onions", "orange_juice", "pasta",
	"pork_raw", "porkcooked", "potato1", "potato2", "potato_bag", "rice", "snack_small",
	"snacks1", "snacks2", "snacks3", "sodacan", "sodacan_001", "sodacan_002", "steak_cooked",
	"steak_raw", "tube1", "tube2", "tube3", "waterbig", "waterfancy", "watersmall", "wqtertall",
]

const TOOLS := [
	"m_bandage", "m_bottle_of_pills_blue", "m_bottle_of_pills_yellow",
	"m_bottle_of_the_pills_yellow", "m_door", "m_first_aid_1", "m_first_aid_2", "m_first_aid_3",
	"m_first_aid_4", "m_first_aid_5", "m_pills", "m_syringe_empty", "m_syringe_green",
	"m_syringe_yellow", "m_wall_mounted_cabinet", "t_bolt_cutters", "t_bolt_cutters_a",
	"t_bolt_cutters_b", "t_bolt_cutters_c", "t_bolt_cutters_d", "t_bolt_cutters_e",
	"t_bolt_cutters_f", "t_bolt_cutters_g", "t_bolt_cutters_h", "t_brush", "t_brush_a",
	"t_brush_b", "t_brush_c", "t_hammer", "t_hammer_a", "t_hammer_b", "t_saw", "t_saw_a",
	"t_saw_b", "t_screwdriver", "t_screwdriver_a", "t_screwdriver_b", "t_spade", "t_spade_a",
	"t_spade_b", "t_spade_c", "t_wrench", "t_wrench_a", "t_wrench_b",
]

const FACILITY := [
	"box|9.000|0.120|7.000|0.000|0.060|0.000|6e4a44",
	"box|0.140|2.550|0.140|-0.950|1.275|-0.950|8f5148",
	"box|0.140|2.550|0.140|-0.950|1.275|0.950|8f5148",
	"box|0.140|2.550|0.140|0.950|1.275|-0.950|8f5148",
	"box|0.140|2.550|0.140|0.950|1.275|0.950|8f5148",
	"box|2.000|0.100|2.000|0.000|1.340|0.000|6b5b4f",
	"box|1.700|0.720|0.060|0.000|1.860|-0.950|c9bda2",
	"box|0.060|0.720|1.700|-0.950|1.860|0.000|c9bda2",
	"box|0.550|0.340|0.040|0.200|1.920|-0.980|4a4d57",
	"box|1.900|0.040|0.040|0.000|2.340|-0.950|8f5148",
	"box|0.046|1.000|0.046|-0.950|1.840|-0.950|8f5148",
	"box|0.046|1.000|0.046|-0.633|1.840|-0.950|8f5148",
	"box|0.046|1.000|0.046|-0.317|1.840|-0.950|8f5148",
	"box|0.046|1.000|0.046|-0.000|1.840|-0.950|8f5148",
	"box|0.046|1.000|0.046|0.317|1.840|-0.950|8f5148",
	"box|0.046|1.000|0.046|0.633|1.840|-0.950|8f5148",
	"box|0.046|1.000|0.046|0.950|1.840|-0.950|8f5148",
	"box|0.040|0.040|1.900|0.950|2.340|0.000|8f5148",
	"box|0.046|1.000|0.046|0.950|1.840|-0.950|8f5148",
	"box|0.046|1.000|0.046|0.950|1.840|-0.633|8f5148",
	"box|0.046|1.000|0.046|0.950|1.840|-0.317|8f5148",
	"box|0.046|1.000|0.046|0.950|1.840|-0.000|8f5148",
	"box|0.046|1.000|0.046|0.950|1.840|0.317|8f5148",
	"box|0.046|1.000|0.046|0.950|1.840|0.633|8f5148",
	"box|0.046|1.000|0.046|0.950|1.840|0.950|8f5148",
	"box|1.900|0.040|0.040|0.000|2.340|0.950|8f5148",
	"box|0.046|1.000|0.046|-0.950|1.840|0.950|8f5148",
	"box|0.046|1.000|0.046|-0.633|1.840|0.950|8f5148",
	"box|0.046|1.000|0.046|-0.317|1.840|0.950|8f5148",
	"box|0.046|1.000|0.046|-0.000|1.840|0.950|8f5148",
	"box|0.046|1.000|0.046|0.317|1.840|0.950|8f5148",
	"box|0.046|1.000|0.046|0.633|1.840|0.950|8f5148",
	"box|0.046|1.000|0.046|0.950|1.840|0.950|8f5148",
	"box|0.040|0.040|1.900|-0.950|2.340|0.000|8f5148",
	"box|0.046|1.000|0.046|-0.950|1.840|-0.950|8f5148",
	"box|0.046|1.000|0.046|-0.950|1.840|-0.633|8f5148",
	"box|0.046|1.000|0.046|-0.950|1.840|-0.317|8f5148",
	"box|0.046|1.000|0.046|-0.950|1.840|-0.000|8f5148",
	"box|0.046|1.000|0.046|-0.950|1.840|0.317|8f5148",
	"box|0.046|1.000|0.046|-0.950|1.840|0.633|8f5148",
	"box|0.046|1.000|0.046|-0.950|1.840|0.950|8f5148",
	"box|2.200|0.080|1.441|0.000|2.925|-0.615|7d9490",
	"box|2.200|0.080|1.441|0.000|2.925|0.615|7d9490",
	"box|0.140|3.150|0.140|2.050|1.575|-0.950|8f5148",
	"box|0.140|3.150|0.140|2.050|1.575|0.950|8f5148",
	"box|0.140|3.150|0.140|3.950|1.575|-0.950|8f5148",
	"box|0.140|3.150|0.140|3.950|1.575|0.950|8f5148",
	"box|2.000|0.100|2.000|3.000|1.940|0.000|6b5b4f",
	"box|1.700|0.720|0.060|3.000|2.460|-0.950|c9bda2",
	"box|0.060|0.720|1.700|2.050|2.460|0.000|c9bda2",
	"box|0.550|0.340|0.040|3.200|2.520|-0.980|4a4d57",
	"box|1.900|0.040|0.040|3.000|2.940|-0.950|8f5148",
	"box|0.046|1.000|0.046|2.050|2.440|-0.950|8f5148",
	"box|0.046|1.000|0.046|2.367|2.440|-0.950|8f5148",
	"box|0.046|1.000|0.046|2.683|2.440|-0.950|8f5148",
	"box|0.046|1.000|0.046|3.000|2.440|-0.950|8f5148",
	"box|0.046|1.000|0.046|3.317|2.440|-0.950|8f5148",
	"box|0.046|1.000|0.046|3.633|2.440|-0.950|8f5148",
	"box|0.046|1.000|0.046|3.950|2.440|-0.950|8f5148",
	"box|0.040|0.040|1.900|3.950|2.940|0.000|8f5148",
	"box|0.046|1.000|0.046|3.950|2.440|-0.950|8f5148",
	"box|0.046|1.000|0.046|3.950|2.440|-0.633|8f5148",
	"box|0.046|1.000|0.046|3.950|2.440|-0.317|8f5148",
	"box|0.046|1.000|0.046|3.950|2.440|-0.000|8f5148",
	"box|0.046|1.000|0.046|3.950|2.440|0.317|8f5148",
	"box|0.046|1.000|0.046|3.950|2.440|0.633|8f5148",
	"box|0.046|1.000|0.046|3.950|2.440|0.950|8f5148",
	"box|1.900|0.040|0.040|3.000|2.940|0.950|8f5148",
	"box|0.046|1.000|0.046|2.050|2.440|0.950|8f5148",
	"box|0.046|1.000|0.046|2.367|2.440|0.950|8f5148",
	"box|0.046|1.000|0.046|2.683|2.440|0.950|8f5148",
	"box|0.046|1.000|0.046|3.000|2.440|0.950|8f5148",
	"box|0.046|1.000|0.046|3.317|2.440|0.950|8f5148",
	"box|0.046|1.000|0.046|3.633|2.440|0.950|8f5148",
	"box|0.046|1.000|0.046|3.950|2.440|0.950|8f5148",
	"box|0.040|0.040|1.900|2.050|2.940|0.000|8f5148",
	"box|0.046|1.000|0.046|2.050|2.440|-0.950|8f5148",
	"box|0.046|1.000|0.046|2.050|2.440|-0.633|8f5148",
	"box|0.046|1.000|0.046|2.050|2.440|-0.317|8f5148",
	"box|0.046|1.000|0.046|2.050|2.440|-0.000|8f5148",
	"box|0.046|1.000|0.046|2.050|2.440|0.317|8f5148",
	"box|0.046|1.000|0.046|2.050|2.440|0.633|8f5148",
	"box|0.046|1.000|0.046|2.050|2.440|0.950|8f5148",
	"box|2.200|0.080|1.441|3.000|3.525|-0.615|c63a2e",
	"box|2.200|0.080|1.441|3.000|3.525|0.615|c63a2e",
	"box|1.100|0.080|1.050|1.550|1.520|0.000|6b5b4f",
	"box|1.100|0.050|0.050|1.550|2.470|-0.520|8f5148",
	"box|0.040|0.950|0.040|1.100|2.000|-0.520|8f5148",
	"box|0.040|0.950|0.040|1.320|2.000|-0.520|8f5148",
	"box|0.040|0.950|0.040|1.540|2.000|-0.520|8f5148",
	"box|0.040|0.950|0.040|1.760|2.000|-0.520|8f5148",
	"box|0.040|0.950|0.040|1.980|2.000|-0.520|8f5148",
	"box|1.100|0.050|0.050|1.550|2.470|0.520|8f5148",
	"box|0.040|0.950|0.040|1.100|2.000|0.520|8f5148",
	"box|0.040|0.950|0.040|1.320|2.000|0.520|8f5148",
	"box|0.040|0.950|0.040|1.540|2.000|0.520|8f5148",
	"box|0.040|0.950|0.040|1.760|2.000|0.520|8f5148",
	"box|0.040|0.950|0.040|1.980|2.000|0.520|8f5148",
	"box|0.270|0.090|1.050|-1.918|0.277|0.000|8b8579",
	"box|0.270|0.090|1.050|-1.654|0.454|0.000|8b8579",
	"box|0.270|0.090|1.050|-1.389|0.631|0.000|8b8579",
	"box|0.270|0.090|1.050|-1.125|0.809|0.000|8b8579",
	"box|0.270|0.090|1.050|-0.861|0.986|0.000|8b8579",
	"box|0.270|0.090|1.050|-0.596|1.163|0.000|8b8579",
	"box|0.270|0.090|1.050|-0.332|1.340|0.000|8b8579",
	"box|2.227|0.050|0.050|-1.125|1.670|-0.555|8f5148",
	"box|0.050|0.950|0.050|-2.050|0.580|-0.555|8f5148",
	"box|0.050|0.950|0.050|-0.200|1.820|-0.555|8f5148",
	"box|2.227|0.050|0.050|-1.125|1.670|0.555|8f5148",
	"box|0.050|0.950|0.050|-2.050|0.580|0.555|8f5148",
	"box|0.050|0.950|0.050|-0.200|1.820|0.555|8f5148",
	"box|3.463|0.060|0.920|5.475|1.120|-0.550|6f7f96",
	"box|3.463|0.260|0.050|5.475|1.290|-1.010|6f7f96",
	"box|3.463|0.260|0.050|5.475|1.290|-0.090|6f7f96",
	"box|0.100|0.300|0.100|7.000|0.150|-0.970|6b5b4f",
	"box|0.100|0.300|0.100|7.000|0.150|-0.130|6b5b4f",
	"box|0.424|0.025|0.251|1.298|0.155|-2.822|2a241f",
	"box|0.450|0.025|0.207|0.064|0.155|-3.053|2a241f",
	"box|0.264|0.025|0.223|-0.649|0.155|2.157|2a241f",
	"box|0.361|0.025|0.475|3.850|0.155|0.509|2a241f",
	"box|0.835|0.025|0.202|3.083|0.155|-1.389|2a241f",
	"box|0.294|0.025|0.325|2.719|0.155|-2.107|2a241f",
	"box|0.623|0.025|0.355|0.411|0.155|-2.886|2a241f",
	"box|0.350|0.025|0.500|-0.623|0.155|-1.227|2a241f",
	"box|0.506|0.025|0.321|2.532|0.155|1.313|2a241f",
	"box|0.582|0.025|0.427|3.226|0.155|1.514|2a241f",
	"box|0.838|0.025|0.235|-0.704|0.155|1.697|2a241f",
	"box|0.528|0.025|0.198|1.447|0.155|1.746|2a241f",
	"box|0.772|0.025|0.327|1.680|0.155|0.623|2a241f",
	"box|0.507|0.025|0.575|3.824|0.155|-0.171|2a241f",
	"box|0.258|0.025|0.510|1.265|0.155|3.254|2a241f",
	"box|0.399|0.025|0.361|1.450|0.155|-3.151|2a241f",
	"box|0.326|0.025|0.235|-3.793|0.155|1.770|2a241f",
	"box|0.376|0.025|0.364|3.194|0.155|-2.768|2a241f",
	"box|0.566|0.025|0.595|2.746|0.155|2.402|2a241f",
	"box|0.482|0.025|0.349|3.304|0.155|3.021|2a241f",
	"box|0.331|0.025|0.289|-2.293|0.155|-0.099|2a241f",
	"box|0.386|0.025|0.182|-0.697|0.155|-0.863|2a241f",
	"box|0.820|0.025|0.505|0.133|0.155|0.776|2a241f",
	"box|0.254|0.025|0.603|2.408|0.155|2.472|2a241f",
	"box|0.467|0.025|0.368|-3.410|0.155|0.886|2a241f",
	"box|0.262|0.025|0.278|-2.904|0.155|-1.056|2a241f",
	"box|0.220|0.025|0.251|-3.427|0.155|-0.900|2a241f",
	"box|0.771|0.025|0.469|-3.022|0.155|-1.635|2a241f",
	"box|0.449|0.025|0.238|3.001|0.155|3.254|2a241f",
	"box|0.525|0.025|0.220|-3.421|0.155|-1.039|2a241f",
	"box|0.742|0.025|0.256|-4.101|0.155|2.977|2a241f",
	"box|0.312|0.025|0.435|-4.067|0.155|0.186|2a241f",
	"box|0.764|0.025|0.507|-2.054|0.155|-0.880|2a241f",
	"box|0.706|0.025|0.430|2.400|0.155|-1.124|2a241f",
	"box|0.731|0.025|0.643|3.033|0.155|2.020|2a241f",
	"box|0.686|0.025|0.287|0.152|0.155|-0.953|2a241f",
	"box|0.238|0.025|0.311|-2.071|0.155|1.271|2a241f",
	"box|0.502|0.025|0.620|4.197|0.155|3.003|2a241f",
	"box|0.359|0.025|0.287|-2.608|0.155|-1.951|2a241f",
	"box|0.787|0.025|0.575|-0.177|0.155|1.010|2a241f",
	"box|0.273|0.025|0.490|3.524|0.155|1.863|2a241f",
	"box|0.521|0.025|0.264|2.487|0.155|-1.105|2a241f",
	"box|0.832|0.025|0.366|-0.848|0.155|2.949|2a241f",
	"box|0.327|0.025|0.240|-3.000|0.155|2.672|2a241f",
	"box|0.312|0.025|0.568|4.131|0.155|1.038|2a241f",
	"box|0.566|0.025|0.242|-4.178|0.155|3.108|2a241f",
	"box|0.349|0.012|0.383|-0.113|1.440|0.632|2a241f",
	"box|0.248|0.012|0.205|-0.352|1.440|-0.441|2a241f",
	"box|0.263|0.012|0.249|-0.627|1.440|0.697|2a241f",
	"box|0.327|0.012|0.292|0.687|1.440|-0.135|2a241f",
	"box|0.341|0.012|0.278|0.040|1.440|-0.818|2a241f",
	"box|0.239|0.012|0.141|0.509|1.440|-0.557|2a241f",
	"box|0.412|0.012|0.285|-0.296|1.440|0.031|2a241f",
	"box|0.431|0.012|0.168|0.103|1.440|-0.428|2a241f",
	"box|0.427|0.012|0.272|0.105|1.440|0.442|2a241f",
	"box|0.322|0.012|0.299|0.009|1.440|0.021|2a241f",
	"box|0.325|0.012|0.279|2.963|2.040|0.751|2a241f",
	"box|0.460|0.012|0.385|2.591|2.040|0.101|2a241f",
	"box|0.449|0.012|0.176|2.357|2.040|-0.098|2a241f",
	"box|0.257|0.012|0.159|3.288|2.040|0.483|2a241f",
	"box|0.229|0.012|0.326|3.272|2.040|-0.607|2a241f",
	"box|0.490|0.012|0.197|3.769|2.040|-0.173|2a241f",
	"box|0.497|0.012|0.356|2.424|2.040|-0.116|2a241f",
	"box|0.289|0.012|0.191|2.691|2.040|0.378|2a241f",
	"box|0.247|0.376|0.020|-0.771|1.499|-0.980|2a241f",
	"box|0.020|0.450|0.238|-0.980|1.379|0.776|2a241f",
	"box|0.301|0.589|0.020|-0.632|1.470|-0.980|2a241f",
	"box|0.020|0.216|0.299|-0.980|1.472|-0.593|2a241f",
	"box|0.217|0.565|0.020|0.510|1.466|-0.980|2a241f",
	"box|0.020|0.260|0.331|-0.980|1.607|0.321|2a241f",
	"box|0.141|0.223|0.020|0.301|1.541|-0.980|2a241f",
	"box|0.020|0.229|0.336|-0.980|1.635|0.483|2a241f",
	"box|0.139|0.542|0.020|-0.693|1.738|-0.980|2a241f",
	"box|0.020|0.382|0.198|-0.980|1.599|0.683|2a241f",
	"box|0.182|0.252|0.020|0.043|1.457|-0.980|2a241f",
	"box|0.020|0.244|0.157|-0.980|1.373|-0.477|2a241f",
	"box|0.192|0.322|0.020|0.415|1.480|-0.980|2a241f",
	"box|0.020|0.400|0.161|-0.980|1.506|-0.771|2a241f",
	"box|0.178|0.206|0.020|0.373|1.598|-0.980|2a241f",
	"box|0.020|0.276|0.229|-0.980|1.771|-0.630|2a241f",
	"box|0.308|0.373|0.020|-0.008|1.726|-0.980|2a241f",
	"box|0.020|0.357|0.237|-0.980|1.659|0.772|2a241f",
	"box|0.199|0.533|0.020|0.331|1.636|-0.980|2a241f",
	"box|0.020|0.362|0.200|-0.980|1.374|-0.592|2a241f",
	"box|0.136|0.496|0.020|-0.391|1.423|-0.980|2a241f",
	"box|0.020|0.234|0.313|-0.980|1.742|0.273|2a241f",
	"box|0.185|0.297|0.020|-0.331|1.557|-0.980|2a241f",
	"box|0.020|0.263|0.223|-0.980|1.468|0.739|2a241f",
	"box|0.344|0.419|0.020|-0.409|1.785|-0.980|2a241f",
	"box|0.020|0.324|0.202|-0.980|1.350|-0.189|2a241f",
	"box|0.229|0.401|0.020|-0.478|1.577|-0.980|2a241f",
	"box|0.020|0.202|0.181|-0.980|1.390|-0.161|2a241f",
	"box|0.207|0.020|0.267|-0.240|2.990|-0.458|2a241f",
	"box|0.397|0.020|0.358|0.341|2.813|0.251|2a241f",
	"box|0.245|0.020|0.359|0.129|3.012|0.485|2a241f",
	"box|0.388|0.020|0.361|0.281|2.933|0.392|2a241f",
	"box|0.450|0.020|0.377|0.294|2.604|0.004|2a241f",
	"box|0.408|0.020|0.251|2.578|3.355|0.183|2a241f",
	"box|0.451|0.020|0.323|3.115|3.536|-0.395|2a241f",
	"box|0.201|0.020|0.375|3.223|3.209|-0.011|2a241f",
	"box|0.220|0.020|0.362|2.777|3.335|0.159|2a241f",
	"box|0.262|0.020|0.363|3.428|3.395|0.229|2a241f",
	"box|0.160|0.787|0.160|-0.950|2.049|-0.950|7a5a44",
	"box|0.160|0.960|0.160|-0.950|2.016|0.950|7a5a44",
	"box|0.160|0.886|0.160|0.950|1.742|-0.950|7a5a44",
	"box|0.160|0.588|0.160|0.950|1.831|0.950|7a5a44",
	"box|0.160|0.946|0.160|2.050|2.671|-0.950|7a5a44",
	"box|0.160|0.841|0.160|2.050|2.461|0.950|7a5a44",
	"box|0.160|0.536|0.160|3.950|2.645|-0.950|7a5a44",
	"box|0.160|0.903|0.160|3.950|2.949|0.950|7a5a44",
]


func _mat(hex_in: String) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color.html(hex_in)
	m.roughness = 0.92
	return m


## One box: mesh plus, optionally, a collider. Returns the mesh so callers can tweak it.
func box(size: Vector3, pos: Vector3, col: String, solid := false,
		rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = _mat(col)
	mi.position = pos
	mi.rotation_degrees = rot
	add_child(mi)
	if solid:
		var sb := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var shp := BoxShape3D.new()
		shp.size = size
		cs.shape = shp
		sb.add_child(cs)
		sb.position = pos
		sb.rotation_degrees = rot
		add_child(sb)
	return mi


func _light(pos: Vector3, col: String, energy: float, rng: float) -> void:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = Color.html(col)
	l.light_energy = energy
	l.omni_range = rng
	add_child(l)


func _item(rel: String, pos: Vector3, yaw := 0.0) -> void:
	var packed: PackedScene = load("res://assets/" + rel)
	if packed == null:
		return
	var n: Node3D = packed.instantiate()
	n.position = pos
	n.rotation.y = yaw
	add_child(n)


## ── paving ───────────────────────────────────────────────────────────────────
## Solid floor slabs, not a texture. The isometric tile sheet in the pack is authored as a
## diamond sprite with transparency; tiling it across a 60 m plane produced a magenta
## checkerboard instead of stones. Flat stone colours read correctly at night and cannot go
## wrong; a proper tile atlas can replace this once it is authored as a seamless square.
func _paving() -> void:
	var w: float = BLOCK.y - BLOCK.x + 8.0
	var d: float = BLOCK.w - BLOCK.z + 6.0
	var cx: float = (BLOCK.x + BLOCK.y) * 0.5
	var cz: float = (BLOCK.z + BLOCK.w) * 0.5
	# the exit corridor: town paving continues 22 m past the wall, walled on both sides, so the
	# woodland mouth sits at its far end rather than against the town.
	var apron := box(Vector3(22.4, 0.06, 9.4), Vector3(85.0, FLOOR_Y + 0.05, -55.5), "6e675a", true)
	_pave(apron, Vector2(22.4, 9.4), Color(0.80, 0.79, 0.75))
	for side_z in [-50.7, -60.3]:
		box(Vector3(22.4, 3.4, 0.8), Vector3(85.0, FLOOR_Y + 1.7, side_z), "3b362f", true)
	# its far end is open: that is where the trail begins
	box(Vector3(0.8, 3.4, 9.4), Vector3(73.8, FLOOR_Y + 1.7, -55.5), "3b362f", false)
	# the whole block
	var whole := box(Vector3(w, 0.04, d), Vector3(cx, FLOOR_Y + 0.02, cz), "5d5a52", true)
	_pave(whole, Vector2(w, d), Color(0.86, 0.86, 0.84))
	# the walkable corridor, a shade lighter so the route reads at a glance
	var corr := box(Vector3(w - 6.0, 0.03, 10.0), Vector3(cx, FLOOR_Y + 0.05, -55.5), "7a7164")
	_pave(corr, Vector2(w - 6.0, 10.0), Color(0.92, 0.90, 0.86))
	# and the two spur stubs running to the shops
	box(Vector3(3.2, 0.03, 17.0), Vector3(58.1, FLOOR_Y + 0.05, -56.0), "736a5e")
	box(Vector3(3.2, 0.03, 8.0), Vector3(50.4, FLOOR_Y + 0.05, -46.5), "736a5e")
	# a centre line of worn paving down the corridor
	box(Vector3(w - 8.0, 0.02, 0.5), Vector3(cx, FLOOR_Y + 0.07, -55.5), "8e8676")
	# lamps down the walkable route: with no light the paving reads as a void at night
	for lx in [10.0, 16.0, 22.0, 28.0, 34.0, 40.0, 46.0]:
		_light(Vector3(lx, FLOOR_Y + 3.6, -55.5), "cfd4c4", 2.2, 12.0)
	_light(Vector3(52.0, FLOOR_Y + 3.4, -55.5), "cfd4c4", 3.4, 14.0)


## Cover a slab with the paving texture at one tile per 1.6 m.
func _pave(mi: MeshInstance3D, size: Vector2, tint: Color) -> void:
	if mi == null:
		return
	var m := StandardMaterial3D.new()
	var tex: Texture2D = load("res://assets/floor_paving.png")
	if tex != null:
		m.albedo_texture = tex
	m.albedo_color = tint
	m.roughness = 0.96
	m.uv1_scale = Vector3(size.x / 1.6, size.y / 1.6, 1.0)
	var wp: Vector3 = mi.global_position if mi.is_inside_tree() else mi.position
	m.uv1_offset = Vector3(fposmod(wp.x / 1.6, 1.0), fposmod(wp.z / 1.6, 1.0), 0.0)
	mi.material_override = m


## ── a shop ───────────────────────────────────────────────────────────────────
## `facing` is +1 when the opening looks toward +Z. Nothing solid is placed inside: the counter
## plus a threshold collider keep her on the street side.
func store(x0: float, x1: float, front_z: float, back_z: float, facing: float,
		kind: String, broken := true) -> void:
	var w: float = x1 - x0
	var d: float = absf(back_z - front_z)
	var cx: float = (x0 + x1) * 0.5
	var zc: float = (front_z + back_z) * 0.5
	var h := 3.3
	var ow := 2.6
	var y0 := FLOOR_Y

	# shell
	box(Vector3(w, 0.04, d), Vector3(cx, y0 + 0.02, zc), "5f5749")
	box(Vector3(w, h, 0.35), Vector3(cx, y0 + h * 0.5, back_z), WALL, true)
	box(Vector3(0.35, h, d), Vector3(x0, y0 + h * 0.5, zc), WALL, true)
	box(Vector3(0.35, h, d), Vector3(x1, y0 + h * 0.5, zc), WALL, true)
	box(Vector3(w + 0.5, 0.24, d + 0.5), Vector3(cx, y0 + h + 0.05, zc), TRIM, true)
	box(Vector3(w, 0.44, 0.30), Vector3(cx, y0 + 3.08, front_z), TRIM, true)
	box(Vector3(0.30, h, 0.32), Vector3(x0 + 0.16, y0 + h * 0.5, front_z), TRIM, true)
	box(Vector3(0.30, h, 0.32), Vector3(x1 - 0.16, y0 + h * 0.5, front_z), TRIM, true)

	# shopfront: sill, jambs, head band, bars, glass — the top two thirds stay open
	var seg_w: float = (w - ow) * 0.5 - 0.3
	for sxw in [-1.0, 1.0]:
		var seg_x: float = cx + sxw * (ow * 0.5 + seg_w * 0.5 + 0.15)
		box(Vector3(seg_w, 0.55, 0.30), Vector3(seg_x, y0 + 0.28, front_z), WALL, true)
		box(Vector3(0.11, 2.60, 0.34), Vector3(seg_x - seg_w * 0.5, y0 + 1.30, front_z),
			FRAME, true)
		box(Vector3(0.11, 2.60, 0.34), Vector3(seg_x + seg_w * 0.5, y0 + 1.30, front_z),
			FRAME, true)
		box(Vector3(seg_w, 0.24, 0.34), Vector3(seg_x, y0 + 2.96, front_z), FRAME, true)
		for i in 7:
			box(Vector3(0.05, 2.35, 0.05),
				Vector3(seg_x - seg_w * 0.5 + seg_w * (float(i) + 0.5) / 7.0, y0 + 1.42,
					front_z - facing * 0.10), BAR, true)
		box(Vector3(seg_w, 0.06, 0.06), Vector3(seg_x, y0 + 1.70, front_z - facing * 0.10),
			BAR)
		if broken:
			for i in 4:
				var sh: float = 0.34 + fmod(float(i) * 0.41, 0.52)
				var shard := box(Vector3(seg_w * 0.09, sh, 0.07),
					Vector3(seg_x - seg_w * 0.40 + i * seg_w * 0.27, y0 + 2.80 - sh * 0.4,
						front_z - facing * 0.02), GLASS)
				shard.rotation_degrees.z = float(i) * 8.0 - 12.0
			for i in 3:
				box(Vector3(seg_w * 0.11, 0.05, 0.15),
					Vector3(seg_x - seg_w * 0.30 + i * seg_w * 0.30, y0 + 0.57,
						front_z - facing * 0.06), GLASS)

	# counter across the opening — her barrier and the owner's trading line
	box(Vector3(ow + 0.6, 0.90, 0.42), Vector3(cx, y0 + 0.45, front_z + facing * 0.28),
		WOOD, true)
	box(Vector3(ow + 0.66, 0.06, 0.52), Vector3(cx, y0 + 0.93, front_z + facing * 0.26), TOPC,
		true)
	box(Vector3(ow + 0.4, 0.34, 0.05), Vector3(cx, y0 + 0.30, front_z + facing * 0.06), DARKW)

	# interior
	box(Vector3(w - 0.6, 2.90, 0.06), Vector3(cx, y0 + 1.45, back_z + facing * 0.21), PLASTER)
	_light(Vector3(cx, y0 + 2.90, zc), "ffe3b8", 3.4, 8.0)
	_light(Vector3(cx, y0 + 1.70, front_z + facing * 1.4), "ffeccd", 1.6, 5.0)
	var strip := box(Vector3(w - 1.0, 0.07, 0.10),
		Vector3(cx, y0 + 2.16, back_z + facing * 1.45), "ffe6b8")
	if strip != null:
		var sm := StandardMaterial3D.new()
		sm.albedo_color = Color(1.0, 0.92, 0.78)
		strip.material_override = sm

	var zback: float = back_z + facing * 1.45
	for u in 3:
		var ux: float = cx + (float(u) - 1.0) * 2.25
		box(Vector3(1.90, 0.08, 0.44), Vector3(ux, y0 + 1.90, zback), WOOD, true)
		for sd in [-1.0, 1.0]:
			box(Vector3(0.07, 1.90, 0.44), Vector3(ux + sd * 0.915, y0 + 0.95, zback), WOOD,
				true)
		for tier in 4:
			var ty: float = 0.24 + float(tier) * 0.46
			box(Vector3(1.80, 0.05, 0.44), Vector3(ux, y0 + ty, zback), WOOD)
			for k in 8:
				var it: float = ux - 0.79 + float(k) * 0.225
				var pick: String = String(_pool(kind, u * 9 + tier * 8 + k))
				_item("%s/%s.glb" % ["tools" if kind == "tools" else "food", pick],
					Vector3(it, y0 + ty + 0.03, zback + facing * 0.04), 0.0)

	# rust and rubble
	for sd in [-1.0, 1.0]:
		for i in 4:
			box(Vector3(0.05, 0.55, 0.85),
				Vector3(cx + sd * (w * 0.5 - 0.22), y0 + 0.60 + float(i) * 0.62,
					zc + (float(i) - 1.5) * 1.1), RUST1 if i % 2 == 0 else RUST2)
	box(Vector3(w * 0.55, 0.52, 0.04), Vector3(cx, y0 + 2.40, back_z + facing * 0.28), "6e4630")
	for i in 6:
		box(Vector3(0.24, 0.11, 0.12),
			Vector3(cx - 1.6 + float(i % 3) * 0.26, y0 + 0.06 + float(int(i) / 3) * 0.12,
				back_z + facing * 0.50), BRICK)
	for i in 14:
		box(Vector3(0.16, 0.08, 0.12),
			Vector3(x0 + 0.6 + fmod(float(i) * 0.37, w - 1.2), y0 + 0.05,
				zc + (float(i % 5) - 2.0) * 0.6), RUBBLE)

	# the painted board, right-hand bay from the street (tools shop has none)
	if kind == "tools":
		return
	var sig_x: float = cx - facing * (ow * 0.5 + seg_w * 0.5 + 0.15)
	var quad := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(1.72, 0.57)
	quad.mesh = qm
	var qmat := StandardMaterial3D.new()
	var stex: Texture2D = load("res://assets/sign_food.png")
	if stex != null:
		qmat.albedo_texture = stex
	qmat.emission_enabled = true
	qmat.emission_texture = stex
	qmat.emission_energy_multiplier = 0.4
	qmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	quad.material_override = qmat
	quad.position = Vector3(sig_x, y0 + 2.02, front_z - facing * 0.16)
	quad.rotation_degrees = Vector3(0, 0.0 if facing > 0.0 else 180.0, 0)
	add_child(quad)
	for sd in [-1.0, 1.0]:
		box(Vector3(0.03, 0.03, 0.03),
			Vector3(sig_x + sd * 0.72, y0 + 2.30, front_z - facing * 0.16), "3a2f24")


func _pool(kind: String, i: int) -> String:
	var p: Array = TOOLS if kind == "tools" else FOOD
	if p.is_empty():
		return "can"
	return String(p[i % p.size()])




## ── the enclosure ────────────────────────────────────────────────────────────
## The orange region on the plan, walled. Nothing here is walkable outside these lines: the
## store blocks close the north and south middle, this wall closes the rest, and the town
## buildings stand outside it as the street facade.
const NORTH_Z := -66.4     # inner face of the north wall
const SOUTH_Z := -43.6     # inner face of the south wall
const WEST_X := 35.8
const EAST_X := 74.0
const WALL_H := 4.2

func _walls() -> void:
	var t := 0.8
	# north: from the west corner to the north shop, then the shop itself, then to the east
	for seg in [[WEST_X, 54.6], [61.6, EAST_X]]:
		box(Vector3(float(seg[1]) - float(seg[0]), WALL_H, t),
			Vector3((float(seg[0]) + float(seg[1])) * 0.5, FLOOR_Y + WALL_H * 0.5,
				NORTH_Z - t * 0.5), "3b362f", true)
	# south: west corner to the south shop, shop, then east
	for seg in [[WEST_X, 46.8], [54.0, EAST_X]]:
		box(Vector3(float(seg[1]) - float(seg[0]), WALL_H, t),
			Vector3((float(seg[0]) + float(seg[1])) * 0.5, FLOOR_Y + WALL_H * 0.5,
				SOUTH_Z + t * 0.5), "3b362f", true)
	# west cap, leaving the corridor mouth open
	box(Vector3(t, WALL_H, absf(-51.0 - SOUTH_Z)), Vector3(WEST_X + t * 0.5, FLOOR_Y + WALL_H * 0.5,
		(SOUTH_Z + -51.0) * 0.5), "3b362f", true)
	box(Vector3(t, WALL_H, absf(NORTH_Z - -60.0)), Vector3(WEST_X + t * 0.5, FLOOR_Y + WALL_H * 0.5,
		(-60.0 + NORTH_Z) * 0.5), "3b362f", true)
	# east cap, leaving the exit open
	box(Vector3(t, WALL_H, absf(-51.0 - SOUTH_Z)), Vector3(EAST_X - t * 0.5, FLOOR_Y + WALL_H * 0.5,
		(SOUTH_Z + -51.0) * 0.5), "3b362f", true)
	box(Vector3(t, WALL_H, absf(NORTH_Z - -60.0)), Vector3(EAST_X - t * 0.5, FLOOR_Y + WALL_H * 0.5,
		(-60.0 + NORTH_Z) * 0.5), "3b362f", true)

	# the town outside those lines: a row of kit buildings along each side
	var kit := ["bldg_apartment_brick", "bldg_house", "bldg_shop_brick_boutique",
		"bldg_apartment_stucco", "bldg_store_hardware", "bldg_diner",
		"bldg_store_bakery", "bldg_workshop_forge", "bldg_store_cafe_corner",
		"bldg_store_books"]
	var n := 0
	var north_cut := {38.0: 3.4, 62.0: 2.6}      # two of the five are roofed husks
	for x in [38.0, 46.0, 54.0, 62.0, 70.0]:
		_bldg(kit[n % kit.size()], Vector3(x, FLOOR_Y, NORTH_Z - 6.5), 180.0, 1.55,
			north_cut.get(x, 0.0))
		n += 1
	var south_cut := {46.0: 4.2, 70.0: 3.0}
	for x in [38.0, 46.0, 54.0, 62.0, 70.0]:
		_bldg(kit[n % kit.size()], Vector3(x, FLOOR_Y, SOUTH_Z + 6.5), 0.0, 1.55,
			south_cut.get(x, 0.0))
		n += 1
	# (the two buildings that used to cap the east end are gone: the exit corridor now runs
	# through that space and they stood square in the middle of it.)


## `cut` > 0 strips the building above that height above its own base: a roofed husk becomes
## a ruin, which is what tells the eye the town is dead rather than merely dirty.
func _bldg(name_in: String, pos: Vector3, yaw: float, scale_in: float, cut := 0.0) -> void:
	var packed: PackedScene = load("res://assets/buildings/%s.glb" % name_in)
	if packed == null:
		return
	var n: Node3D = packed.instantiate()
	n.position = pos
	n.rotation_degrees.y = yaw
	n.scale = Vector3.ONE * scale_in
	# lean a few degrees and let a couple settle into their own rubble
	var r := RandomNumberGenerator.new()
	r.seed = int(absf(pos.x) * 37.0 + absf(pos.z) * 11.0)
	n.rotation_degrees.x = r.randf_range(-2.5, 2.5)
	n.rotation_degrees.z = r.randf_range(-2.5, 2.5)
	n.position.y = pos.y - r.randf_range(0.0, 0.6)
	# uneven scale on a couple, so no two neighbours agree
	if r.randf() < 0.35:
		n.scale = Vector3(scale_in * r.randf_range(0.85, 1.15), scale_in,
			scale_in * r.randf_range(0.85, 1.15))
	add_child(n)
	if cut > 0.0:
		for mi in n.find_children("*", "MeshInstance3D", true, false):
			var m2 := mi as MeshInstance3D
			var wy: float = m2.global_position.y if m2.is_inside_tree() \
				else pos.y + m2.position.y * scale_in
			if wy > pos.y + cut:
				m2.queue_free()




## ── devastation ──────────────────────────────────────────────────────────────
## The town should read as post-collapse, not as a clean set. Everything here is geometry, no
## new lighting: rubble against the wall bases, bent rebar, a burnt car, fallen slabs across
## the walkable floor, and the buildings themselves leaning.
func _devastation() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 517
	var rubble_cols := ["6b655a", "5d574c", "746c5e", "554f45"]

	# rubble banked against the walls, all the way round
	for i in 22:
		var along: float = rng.randf_range(WEST_X + 1.0, EAST_X - 1.0)
		var north_side: bool = i % 2 == 0
		var zz: float = NORTH_Z + 0.5 if north_side else SOUTH_Z - 0.5
		box(Vector3(rng.randf_range(1.0, 2.6), rng.randf_range(0.2, 0.7), rng.randf_range(0.6, 1.4)),
			Vector3(along, FLOOR_Y + 0.15, zz + (0.42 if north_side else -0.42)),
			rubble_cols[i % rubble_cols.size()], false,
			Vector3(rng.randf_range(-9, 9), rng.randf_range(0, 90), rng.randf_range(-9, 9)))
		for k in 3:
			box(Vector3(rng.randf_range(0.18, 0.5), rng.randf_range(0.1, 0.28),
					rng.randf_range(0.16, 0.4)),
				Vector3(along + rng.randf_range(-1.3, 1.3), FLOOR_Y + 0.07,
					zz + (0.42 if north_side else -0.42) + rng.randf_range(-1.0, 1.0)),
				rubble_cols[(i + k) % rubble_cols.size()], false,
				Vector3(0, rng.randf_range(0, 90), 0))

	# bent rebar out of the rubble
	for i in 10:
		var rx: float = rng.randf_range(WEST_X + 2.0, EAST_X - 2.0)
		var rz: float = NORTH_Z + 0.6 if i % 2 == 0 else SOUTH_Z - 0.6
		for k in 3:
			box(Vector3(0.035, rng.randf_range(0.7, 1.5), 0.035),
				Vector3(rx + k * 0.22, FLOOR_Y + 0.6, rz + k * 0.10), "8a5a3c", false,
				Vector3(rng.randf_range(-22, 22), rng.randf_range(0, 60),
					rng.randf_range(-26, 26)))

	# fallen slabs and planks across the walkable floor
	for i in 16:
		var px: float = rng.randf_range(WEST_X + 2.0, EAST_X - 2.0)
		var pz: float = rng.randf_range(-64.0, -46.0)
		if absf(pz - -55.5) < 4.0 and rng.randf() < 0.6:
			continue        # keep the middle of the route walkable
		box(Vector3(rng.randf_range(0.9, 2.4), 0.09, rng.randf_range(0.5, 1.3)),
			Vector3(px, FLOOR_Y + 0.09, pz), rubble_cols[i % rubble_cols.size()], false,
			Vector3(rng.randf_range(-14, 14), rng.randf_range(0, 90), rng.randf_range(-14, 14)))

	# a burnt-out car on the corridor, the only thing that size in the space
	var car := Vector3(41.5, FLOOR_Y, -52.6)
	box(Vector3(1.9, 0.72, 4.1), car + Vector3(0, 0.62, 0), "2b2723", true, Vector3(0, 8, -3))
	box(Vector3(1.7, 0.62, 1.9), car + Vector3(0.05, 1.24, -0.3), "211e1b", false,
		Vector3(0, 8, -3))
	box(Vector3(1.72, 0.34, 0.06), car + Vector3(0.05, 1.30, -1.25), "3a332c", false,
		Vector3(0, 8, -3))
	for sd in [-1.0, 1.0]:
		for dz in [-1.35, 1.35]:
			var wmi := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.36
			cm.bottom_radius = 0.36
			cm.height = 0.24
			wmi.mesh = cm
			wmi.material_override = _mat("17181a")
			wmi.position = car + Vector3(sd * 0.98, 0.36, dz)
			wmi.rotation = Vector3(0, 8.0, PI * 0.5)
			add_child(wmi)

	# broken wall tops: gaps knocked out of the enclosure above head height
	for i in 8:
		var gx: float = rng.randf_range(WEST_X + 2.0, EAST_X - 2.0)
		var north_side2: bool = i % 2 == 0
		box(Vector3(rng.randf_range(1.2, 2.8), rng.randf_range(0.5, 1.1), 0.9),
			Vector3(gx, FLOOR_Y + WALL_H - rng.randf_range(0.1, 0.5),
				(NORTH_Z - 0.4) if north_side2 else (SOUTH_Z + 0.4)),
			"4a443b", false, Vector3(rng.randf_range(-6, 6), 0, rng.randf_range(-8, 8)))




## Cheap, high-readability detail on the facades and the street: boards over the windows, a
## lamp post knocked off vertical, cable drops hanging across the road, and a container that
## fell off something.
func _street_detail() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 971
	# boarded windows on the south row, which faces the street
	for wx in [38.0, 42.0, 50.0, 54.0, 58.0, 66.0, 70.0]:
		var wy: float = rng.randf_range(1.2, 1.7)
		for k in 3:
			box(Vector3(rng.randf_range(0.9, 1.3), 0.13, 0.05),
				Vector3(wx + rng.randf_range(-0.15, 0.15), wy + k * 0.2,
					SOUTH_Z + 2.05), "4a3a28", false,
				Vector3(0, rng.randf_range(-8, 8), rng.randf_range(-6, 6)))
		for k in 3:
			box(Vector3(rng.randf_range(0.9, 1.3), 0.13, 0.05),
				Vector3(wx + rng.randf_range(-0.15, 0.15), wy + 1.6 + k * 0.2,
					NORTH_Z - 2.05), "4a3a28", false,
				Vector3(0, rng.randf_range(-8, 8), rng.randf_range(-6, 6)))

	# a lamp post sheared off at the base and lying across the pavement
	var lp := Vector3(44.0, FLOOR_Y + 0.32, -58.6)
	box(Vector3(0.18, 7.0, 0.18), lp + Vector3(2.9, 0.1, 0.0), "33362f", true,
		Vector3(0, 0, 78))
	box(Vector3(0.9, 0.28, 0.4), lp + Vector3(5.6, 0.02, 0.0), "4a4d42", false,
		Vector3(0, 0, 74))
	box(Vector3(0.34, 0.5, 0.34), lp, "3c3f37", false)

	# cable drops hanging into the street from the wall tops
	for i in 5:
		var x0: float = rng.randf_range(WEST_X + 3.0, EAST_X - 3.0)
		var a := Vector3(x0, FLOOR_Y + WALL_H - 0.3, NORTH_Z + 0.6)
		var b := Vector3(x0 + rng.randf_range(-3.0, 3.0), FLOOR_Y + 0.3,
			NORTH_Z + rng.randf_range(2.0, 5.0))
		for k in 8:
			var t0 := float(k) / 8.0
			var t1 := float(k + 1) / 8.0
			var p0: Vector3 = a.lerp(b, t0) + Vector3(0, -0.8 * sin(t0 * PI), 0)
			var p1: Vector3 = a.lerp(b, t1) + Vector3(0, -0.8 * sin(t1 * PI), 0)
			var seg := box(Vector3(0.04, 0.04, p0.distance_to(p1)), (p0 + p1) * 0.5,
				"1b1e1f", false)
			var dir := (p1 - p0).normalized()
			if dir.length() > 0.001:
				seg.basis = Basis.looking_at(dir, Vector3.UP)

	# a shipping container on its side, half in the wall
	var ct := Vector3(68.0, FLOOR_Y, -47.0)
	box(Vector3(2.45, 2.45, 6.0), ct + Vector3(0, 1.2, 0), "7a3f2c", true,
		Vector3(0, 22, 90))
	box(Vector3(2.5, 0.08, 6.05), ct + Vector3(-1.24, 1.2, 0), "8d4a34", false,
		Vector3(0, 22, 90))


## ── the play facility ────────────────────────────────────────────────────────
func facility(cx: float, cz: float) -> void:
	for row in FACILITY:
		var bits: PackedStringArray = String(row).split("|")
		if bits.size() < 8:
			continue
		var kind := bits[0]
		var a := float(bits[1])
		var b := float(bits[2])
		var c := float(bits[3])
		var pos := Vector3(cx + float(bits[4]), FLOOR_Y + float(bits[5]), cz + float(bits[6]))
		var col := bits[7]
		if kind == "box":
			box(Vector3(a, b, c), pos, col, true)
		else:
			var mi := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = a
			cm.bottom_radius = a
			cm.height = b
			cm.radial_segments = 14
			mi.mesh = cm
			mi.material_override = _mat(col)
			mi.position = pos
			add_child(mi)


## ── entry point ──────────────────────────────────────────────────────────────
func build() -> int:
	_paving()
	store(54.6, 61.6, -60.5, -66.0, 1.0, "food", true)
	store(46.8, 54.0, -49.4, -44.0, -1.0, "tools", true)
	facility(54.3, -55.5)
	_walls()
	_devastation()
	_street_detail()
	return get_child_count()
