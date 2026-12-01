shader_type spatial;
render_mode unshaded,world_vertex_coords;
void vertex(){VERTEX.y+=mod(MODEL_MATRIX[3].y-TIME*11.0,10.0)-MODEL_MATRIX[3].y;}
void fragment(){ALBEDO=vec3(0.19,0.26,0.30);}
