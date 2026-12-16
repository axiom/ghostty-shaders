// A Christmas grove reflected in a midnight lake under the northern lights.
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

vec3 aurora(vec3 sky, vec2 p, float t)
{
    float u = p.x * 0.024 + t * 0.12;
    float bend = sin(u) + 0.36 * sin(2.7 * u - t * 0.31);
    float h = p.y - 122.0 - 24.0 * bend;
    float ray = p.x + 0.18 * h + 8.0 * bend;
    float folds = 0.64 + 0.22 * sin(0.31 * ray) + 0.14 * sin(1.24 * ray + t * 0.4);
    float veil = smoothstep(-12.0, 8.0, h) * exp(-max(h, 0.0) / 44.0);
    vec3 tint = mix(vec3(0.07, 0.87, 0.63), vec3(0.52, 0.29, 0.91), smoothstep(0.0, 58.0, h));
    return mix(sky, tint, 0.21 * veil * folds);
}

vec3 shore(vec3 sky, vec2 p, float t)
{
    float id = floor(p.x / 30.0);
    float x = mod(p.x, 30.0) - 15.0;
    float r = seed(vec2(id, 7));
    float height = floor(14.0 + 35.0 * r);
    float down = height - p.y;
    float tier = down / (height * 0.21);
    float width = down * 0.21 + height * 0.08 * fract(tier);
    float trunk = floor(2.0 + height * 0.08);
    if (p.y < trunk && abs(x) <= floor(height * 0.04))
        sky = mix(sky, vec3(0.45, 0.28, 0.20), 0.48);
    if (p.y >= trunk && down >= 0.0 && abs(x) < width) {
        sky = mix(sky, vec3(0.03, 0.26, 0.29), 0.26 + 0.34 * fract(tier));
        if (r > 0.42) {
            float wire = down - 1.6 * cos(x * 0.28);
            vec2 bulb = mod(vec2(x, wire), vec2(4, 7)) - vec2(2, 3);
            float twinkle = 0.38 + 0.12 * sin(t * 1.9 + x + id);
            vec3 light = mod(floor(wire / 7.0), 2.0) < 1.0 ? vec3(1, 0.68, 0.2) : vec3(1, 0.18, 0.24);
            sky = mix(sky, light, twinkle * exp(-0.85 * dot(bulb, bulb)));
        }
    }
    if (r > 0.72) {
        vec2 q = abs(vec2(x, down + 1.0));
        float star = q.x + q.y + 3.0 * min(q.x, q.y);
        float flash = smoothstep(0.93, 1.0, sin(t * (0.8 + 0.5 * seed(vec2(id, 3))) + id * 2.4));
        float rays = (0.52 + 0.17 * flash) * exp(-(0.38 - 0.16 * flash) * star);
        float halo = (0.18 + 0.12 * flash) * exp(-0.05 * dot(q, q));
        sky = mix(sky, vec3(1, 0.82, 0.42), rays + halo);
    }
    return sky;
}

void mainImage(out vec4 fragColor, in vec2 fragCoord)
{
    vec4 src = texture(iChannel0, fragCoord / iResolution.xy);
    vec3 bg = pow((iBackgroundColor + 0.055) / 1.055, vec3(2.4));
    float blank = 1.0 - smoothstep(0.006, 0.08, length(src.rgb - bg * src.a));
    float scale = max(1.0, min(iResolution.y, iResolution.x) / 250.0);
    vec2 uv = fragCoord / scale;
    float t = speed * iTime;
    float snow = 0.25 * flakes(uv, 17.0, t, 6.0, 0.6)
               + 0.44 * flakes(uv + 43.0, 31.0, t, 13.0, 1.0);
    float day = smoothstep(0.35, 0.7, iBackgroundColor.g);
    vec3 frost = mix(vec3(0.86, 0.95, 1), vec3(0.13, 0.39, 0.64), day);
    vec2 p = uv - vec2(0, 34);
    vec3 sky = mix(iBackgroundColor, vec3(0.12, 0.42, 0.65), 0.16 * exp(-abs(p.y) / 42.0));
    if (p.y > 60.0)
        sky = aurora(sky, p, t);
    else if (p.y >= 0.0)
        sky = shore(sky, floor(p), t);
    else {
        float row = floor(p.y);
        float ripple = sin(row * 2.4 + 1.3 * t + p.x * 0.05) + sin(row * 5.6 - t);
        vec2 mirror = vec2(p.x + ripple * (0.5 - 0.09 * row), -1.6 * row);
        sky = mix(sky, shore(sky, floor(mirror), t), 0.48 * exp(row / 20.0));
    }
    sky = mix(sky, frost, snow * mix(0.24, 1.0, smoothstep(-8.0, 22.0, p.y)));
    vec3 art = pow((sky + 0.055) / 1.055, vec3(2.4));
    fragColor = vec4(mix(src.rgb, art * src.a, strength * blank), src.a);
}
