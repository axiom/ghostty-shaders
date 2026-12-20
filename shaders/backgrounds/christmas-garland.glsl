// Glass baubles and fairy lights across the top of a snowy window.
const float strength = 1.0;
const float speed = 1.0;

float seed(vec2 id)
{
    return fract(52.982 * fract(dot(id, vec2(0.06711, 0.00584))));
}

// Travel between wind offsets, pausing between gusts. Both depths share the weather.
float wind(float t)
{
    float cycle = t / 14.0;
    float n = floor(cycle);
    float start = 0.04 + 0.16 * seed(vec2(n, 9));
    float progress = smoothstep(start, start + 0.5 + 0.25 * seed(vec2(n, 4)), fract(cycle));
    return 270.0 * (mix(seed(vec2(n, 2)), seed(vec2(n + 1.0, 2)), progress) - 0.5);
}

float flakes(vec2 p, float size, float t, float fall, float depth)
{
    // Each falling row catches the gust at a different time.
    p.y += t * fall;
    float lag = seed(vec2(floor(p.y / size), size));
    p.x -= depth * wind(t - 2.8 * lag) + 0.09 * fall * t;
    vec2 cell = floor(p / size);
    float r = seed(cell);
    vec2 offset = fract(r * vec2(43, 17)) - 0.5;
    float sway = seed(cell.yx + 13.0);
    offset.x += 0.32 * sin(t * (0.7 + 1.8 * sway) + r * 23.0);
    vec2 d = mod(p, size) - size * (0.5 + vec2(0.54, 0.67) * offset);
    return (0.35 + 0.65 * r) * (1.0 - smoothstep(0.15, 0.15 + size * 0.046, length(d)));
}

// Crossfade between three eight-second string-light programs.
float stringLight(float socket, float phase, float t)
{
    float cycle = mod(t, 24.0);
    float chase = smoothstep(-0.35, 0.92, cos(0.7854 * socket - 3.2 * t));
    float alternate = smoothstep(-0.55, 0.55, sin(3.14 * t) * (1.0 - 2.0 * mod(socket, 2.0)));
    float sparkle = smoothstep(-0.6, 0.85, sin((2.0 + phase * 2.0) * t + phase * 37.0));
    float pattern = mix(chase, alternate, smoothstep(7.0, 8.0, cycle));
    pattern = mix(pattern, sparkle, smoothstep(15.0, 16.0, cycle));
    return 0.23 + 0.77 * mix(pattern, chase, smoothstep(23.0, 24.0, cycle));
}

vec3 garland(vec3 sky, vec2 p, float t, float breeze)
{
    float id = floor(p.x / 40.0);
    float r = seed(vec2(id, 8));
    float x = mod(p.x, 40.0) - 20.0;
    float cord = 10.0 + 6.0 * cos(p.x * 0.03927);
    float y = p.y - cord;
    sky = mix(sky, vec3(0.09, 0.36, 0.26), 0.52 * (1.0 - smoothstep(0.5, 1.6, abs(y))));

    // A separate socket every ten units, following the sag of the cord.
    float socket = floor(p.x / 10.0);
    float phase = seed(vec2(socket, 5));
    vec2 bulb = vec2(mod(p.x, 10.0) - 5.0, y - 1.0);
    vec3 tint = phase < 0.33 ? vec3(1, 0.21, 0.19) : phase < 0.66 ? vec3(0.24, 0.95, 0.69)
                                                                  : vec3(1, 0.74, 0.24);
    float d = dot(bulb, bulb);
    float pulse = stringLight(socket, phase, t);
    sky = mix(sky, tint, pulse * (0.58 * exp(-0.6 * d) + 0.22 * exp(-0.042 * d)));

    float drop = 13.0 + 20.0 * r + 19.0 * smoothstep(0.68, 0.96, r);
    float radius = 5.0 + 3.0 * fract(13.0 * r);
    float anchor = 10.0 + 6.0 * cos((id * 40.0 + 20.0) * 0.03927);
    float h = p.y - anchor;
    float swing = 0.035 * sin(t * 1.8 + id) + 0.01 * breeze;
    vec2 q = vec2(x - swing * clamp(h, 0.0, drop), h - drop);
    vec3 gold = vec3(1, 0.73, 0.32);
    if (h >= 0.0 && h < drop) {
        float width = q.y < -radius - 1.8 ? 0.35 : 1.8;
        sky = mix(sky, gold, 0.38 * (1.0 - smoothstep(width, width + 0.6, abs(q.x))));
    }
    q /= radius;
    float dist = length(q);
    vec3 glass = mod(id, 2.0) < 1.0 ? vec3(0.92, 0.1, 0.19) : vec3(0.05, 0.67, 0.54);
    float light = 0.85 + 0.15 * sin(t * (1.4 + r) + 23.0 * r);
    // Taper the halo before the edge of the ornament's swinging space.
    float bloom = exp(-0.64 * dist * dist) * (1.0 - smoothstep(12.0, 20.0, abs(x)));
    sky = mix(sky, glass, 0.55 * light * bloom);
    if (dist < 1.0) {
        float stripe = abs(q.y - 0.16 * cos(10.0 * q.x));
        glass = mix(glass, gold, 0.85 * (1.0 - smoothstep(0.04, 0.15, stripe)));
        vec2 glint = q + vec2(0.36, 0.48);
        glass = mix(glass, vec3(1), exp(-36.0 * dot(glint, glint)));
        sky = mix(sky, glass, 0.39 - 0.13 * q.y + 0.13 * smoothstep(0.8, 1.0, dist));
        vec2 lamp = q + vec2(0, 0.17);
        float core = dot(lamp, lamp);
        sky = mix(sky, vec3(1, 0.94, 0.7), light * (0.58 * exp(-22.0 * core) + 0.42 * exp(-4.0 * core)));
    }
    return sky;
}

void mainImage(out vec4 fragColor, in vec2 fragCoord)
{
    vec4 src = texture(iChannel0, fragCoord / iResolution.xy);
    vec3 bg = pow((iBackgroundColor + 0.055) / 1.055, vec3(2.4));
    float blank = 1.0 - smoothstep(0.06, 0.09, length(sqrt(src.rgb) - sqrt(bg * src.a)));
    // Estimate row height from the cursor, using width for an underline cursor.
    float cellHeight = iCurrentCursor.w < 0.5 * iCurrentCursor.z ? 2.0 * iCurrentCursor.z : iCurrentCursor.w;
    float cap = 50.0 * (cellHeight > 0.0 ? cellHeight : 22.0);
    float scale = max(1.0, min(min(iResolution.y, iResolution.x), cap) / 250.0);
    vec2 uv = fragCoord / scale;
    float t = speed * iTime;
    float snow = 0.25 * flakes(uv, 17.0, t, 6.0, 0.6)
        + 0.44 * flakes(uv + 43.0, 31.0, t, 13.0, 1.0);
    float day = smoothstep(0.35, 0.7, iBackgroundColor.g);
    vec3 frost = mix(vec3(0.86, 0.95, 1), vec3(0.13, 0.39, 0.64), day);
    vec3 sky = mix(iBackgroundColor, frost, snow * mix(0.35, 1.0, smoothstep(0.0, 38.0, uv.y)));
    vec2 top = vec2(uv.x, iResolution.y / scale - uv.y);
    if (top.y < 94.0)
        sky = garland(sky, top, t, wind(t) - wind(t - 0.35));
    vec3 art = pow((sky + 0.055) / 1.055, vec3(2.4));
    fragColor = vec4(mix(src.rgb, art * src.a, strength * blank), src.a);
}
