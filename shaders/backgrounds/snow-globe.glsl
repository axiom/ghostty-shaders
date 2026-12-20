// Snow Globe. A candlelit village at dusk under gusts of snow.
const float strength = 1.0;
const float speed = 1.0;
const float village = 0.16;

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

vec3 fir(vec3 sky, vec2 p, float height, bool festive, float t)
{
    float x = abs(p.x);
    float down = height - p.y;
    if (x > height * 0.42 || p.y < 0.0)
        return sky;
    if (x < height * 0.045 && p.y < height * 0.2)
        sky = vec3(0.25, 0.17, 0.19);
    float tier = height * 0.18;
    float width = down * 0.31 + mod(down, tier) * 0.45;
    if (down >= 0.0 && down < tier * 5.0 && x <= width) {
        sky = mix(vec3(0.04, 0.21, 0.26), vec3(0.12, 0.42, 0.42), fract(down / tier));
        if (width - x < 1.2 || down < 2.0)
            sky = vec3(0.69, 0.86, 0.94);
        if (festive) {
            vec2 wire = vec2(p.x, down + 0.24 * x);
            vec2 bulb = mod(wire, vec2(5, 8)) - vec2(2, 4);
            float r = seed(floor(wire / vec2(5, 8)));
            vec3 light = r < 0.35 ? vec3(1, 0.15, 0.22) : r < 0.65 ? vec3(0.18, 1, 0.86)
                                                                   : vec3(1, 0.82, 0.24);
            sky = mix(sky, light, exp(-0.65 * dot(bulb, bulb)) * (0.8 + 0.2 * sin(t * 2.0 + r * 53.0)));
        }
    }
    if (festive) {
        float y = abs(down + 2.0);
        float star = x + y + 2.0 * min(x, y);
        float flash = smoothstep(0.93, 1.0, sin(t + 0.6 * sin(0.37 * t)));
        float halo = (0.32 + 0.28 * flash) * exp(-0.025 * (x * x + y * y));
        float rays = flash * exp(-0.26 * max(star - 4.0, 0.0));
        vec3 gold = vec3(1, 0.81 + 0.16 * flash, 0.28);
        sky = mix(sky, gold, star <= 4.0 ? 1.0 : max(halo, rays));
    }
    return sky;
}

vec3 cottage(vec3 sky, vec2 p, float r)
{
    float x = abs(p.x);
    float roof = 22.0 - floor(0.8 * x);
    if (p.y < 0.0 || x > 14.0)
        return sky;
    if (abs(p.x - 7.0) <= 1.0 && p.y <= 22.0)
        sky = p.y == 22.0 ? vec3(0.83, 0.91, 1) : vec3(0.35, 0.23, 0.26);
    if (p.y > roof)
        return sky;
    if (p.y > roof - 3.0)
        return vec3(0.83, 0.91, 1);
    if (p.y > roof - 5.0)
        return vec3(0.22, 0.18, 0.26);
    if (x <= 11.0)
        return mix(vec3(0.53, 0.19, 0.2), vec3(0.24, 0.32, 0.46), r);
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
    vec2 p = floor(uv);
    float t = speed * iTime;
    float day = smoothstep(0.35, 0.7, iBackgroundColor.g);
    vec3 frost = mix(vec3(0.86, 0.95, 1), vec3(0.13, 0.39, 0.64), day);
    vec3 sky = mix(iBackgroundColor, vec3(0.31, 0.56, 0.81), 0.10 * exp(-p.y / 82.0));

    if (p.y < 80.0) {
        float hill = 21.0 + 5.0 * sin(p.x * 0.036);
        vec3 scene = sky;
        if (p.y < hill)
            scene = vec3(0.45, 0.61, 0.78);
        vec2 grove = vec2(mod(p.x, 13.0) - 6.0, p.y - floor(hill) + 3.0);
        scene = fir(scene, grove, 10.0 + 12.0 * seed(vec2(floor(p.x / 13.0), 1)), false, t);
        scene = mix(sky, scene, 0.45);

        float tree = floor(0.82 * iResolution.x / scale);
        float lot = floor((p.x - tree + 21.0) / 42.0);
        vec2 local = vec2(p.x - tree - lot * 42.0, p.y - 7.0);
        float r = seed(vec2(lot, 3));
        if (lot != 0.0 && r < 0.35)
            scene = fir(scene, local, 24.0 + 42.0 * r, false, t);
        else if (lot != 0.0) {
            scene = cottage(scene, local, r);
            vec2 window = abs(vec2(abs(local.x) - 6.0, local.y - 6.0));
            if (window.x <= 2.0 && window.y <= 2.0 && min(window.x, window.y) > 0.0)
                scene = vec3(1, 0.76, 0.27);
            scene = mix(scene, vec3(1, 0.59, 0.18), 0.26 * exp(-0.09 * dot(window, window)));
        }
        float drift = 8.0 + 2.0 * sin(p.x * 0.084);
        if (p.y <= drift)
            scene = p.y > drift - 2.0 ? vec3(0.88, 0.95, 1) : vec3(0.59, 0.75, 0.91);
        sky = mix(sky, scene, village);
        if (lot == 0.0 && p.y > drift) {
            vec3 festive = fir(sky, local, 55.0, true, t);
            float glow = smoothstep(0.45, 0.85, max(festive.r, festive.g) - min(festive.r, festive.b));
            sky = mix(sky, festive, 0.42 + 0.34 * glow);
        }
    }
    float snow = 0.36 * flakes(uv, 17.0, t, 6.0, 0.6)
        + 0.59 * flakes(uv + 43.0, 31.0, t, 13.0, 1.0);
    sky = mix(sky, frost, snow * mix(0.3, 1.0, smoothstep(8.0, 45.0, uv.y)));
    vec3 art = pow((sky + 0.055) / 1.055, vec3(2.4));
    fragColor = vec4(mix(src.rgb, art * src.a, strength * blank), src.a);
}
