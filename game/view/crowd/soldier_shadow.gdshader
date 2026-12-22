shader_type spatial;
render_mode cull_disabled, unshaded;
// the simplest soldier there is, who only casts a shadow
#define FAR
#define SHADOW_ONLY
#include "res://view/crowd/soldier.gdshaderinc"
