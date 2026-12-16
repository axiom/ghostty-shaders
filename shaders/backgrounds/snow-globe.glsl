// Christmas Eve in miniature. One landscape pixel is about 1/250 of the view.
const float strength = 1.0;
const float speed = 1.0;

float seed(vec2 id)
{
    return fract(52.982 * fract(dot(id, vec2(0.06711, 0.00584))));
}

float snowfall(vec2 p, float size, float t)
{
    p += vec2(-0.27 * t + 2.0 * sin(t * 0.21), t);
    vec2 cell = floor(p / size);
    float r = seed(cell);
    vec2 offset = vec2(fract(r * 43.0), fract(r * 17.0)) - 0.5;
    offset.x += 0.15 * sin(t * 0.27 + r * 23.0);
    vec2 d = mod(p, size) - size * (0.5 + 0.67 * offset);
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
        sky = mix(sky, vec3(1, 0.81, 0.28), star <= 4.0 ? 1.0 : 0.32 * exp(-0.025 * (x * x + y * y)));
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

vec4 terminalPixel(vec2 coord)
{
    return texture(iChannel0, clamp(coord, vec2(0.5), iResolution.xy - 0.5) / iResolution.xy);
}

bool isBackground(vec2 coord, vec3 bg)
{
    vec4 pixel = terminalPixel(coord);
    return length(pixel.rgb - bg * pixel.a) <= 0.006;
}

bool thinStroke(vec2 coord, vec3 bg)
{
    // A narrow stroke returns to background on both sides along at least
    // one axis. A solid panel edge only returns to background on one side.
    vec2 span = vec2(4.0, 0.0);
    return (isBackground(coord - span, bg) && isBackground(coord + span, bg))
        || (isBackground(coord - span.yx, bg) && isBackground(coord + span.yx, bg));
}

vec3 readableText(vec2 coord, vec4 src, vec3 bg, vec3 art, float day)
{
    const vec3 luma = vec3(0.2126, 0.7152, 0.0722);
    vec3 base = bg * src.a;
    vec3 stroke = src.rgb - base;
    float delta = length(stroke);
    float blank = 1.0 - smoothstep(0.006, 0.08, delta);
    vec3 color = mix(src.rgb, art * src.a, blank);
    // Estimate stroke brightness from its core, not its antialiased fringe.
    float peak = abs(dot(stroke, luma));
    float ink = 0.0;
    float text = dot(bg, luma);
    for (int y = -2; y <= 2; ++y) {
        for (int x = -2; x <= 2; ++x) {
            vec2 d = vec2(x, y);
            vec2 tap = coord + d;
            vec4 sampleColor = terminalPixel(tap);
            vec3 diff = sampleColor.rgb - bg * sampleColor.a;
            float amount = smoothstep(0.006, 0.08, length(diff));
            if (amount == 0.0 || !thinStroke(tap, bg))
                continue;
            float brightness = dot(sampleColor.rgb, luma) / max(sampleColor.a, 0.001);
            if (dot(d, d) <= 2.0)
                peak = max(peak, abs(dot(diff, luma)));
            text = day < 0.5 ? max(text, brightness) : min(text, brightness);
            ink += amount * exp(-0.32 * dot(d, d));
        }
    }
    // Fade scenery toward the terminal background where it competes with text.
    float scene = dot(art, luma);
    float contrast = mix((text + 0.05) / (scene + 0.05), (scene + 0.05) / (text + 0.05), day);
    float fade = (1.0 - exp(-0.8 * ink)) * (1.0 - smoothstep(3.0, 5.0, contrast));
    color = mix(color, src.rgb, fade);

    // Lift dim strokes toward white on dark themes (black on light themes).
    // Scale the correction by coverage to keep the edges antialiased.
    float target = mix(0.36, 0.84, day);
    float coverage = abs(dot(stroke, luma)) / max(peak, 0.04);
    float boost = max(target - peak, 0.0) / max(1.0 - peak, 0.01);
    vec3 lifted = mix(color, vec3((1.0 - day) * src.a), boost * coverage);
    return mix(color, lifted, smoothstep(0.0, 0.8, ink));
}

void mainImage(out vec4 fragColor, in vec2 fragCoord)
{
    vec4 src = texture(iChannel0, fragCoord / iResolution.xy);
    vec3 bg = pow((iBackgroundColor + 0.055) / 1.055, vec3(2.4));
    float scale = max(1.0, min(iResolution.y, iResolution.x) / 250.0);
    vec2 uv = fragCoord / scale;
    vec2 p = floor(uv);
    float t = speed * iTime;
    float day = smoothstep(0.35, 0.7, iBackgroundColor.g);
    vec3 frost = mix(vec3(0.86, 0.95, 1), vec3(0.13, 0.39, 0.64), day);
    vec3 sky = mix(iBackgroundColor, vec3(0.31, 0.56, 0.81), 0.24 * exp(-p.y / 82.0));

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
        if (lot == 0.0)
            scene = fir(scene, local, 55.0, true, t);
        else if (r < 0.35)
            scene = fir(scene, local, 24.0 + 42.0 * r, false, t);
        else {
            scene = cottage(scene, local, r);
            vec2 window = abs(vec2(abs(local.x) - 6.0, local.y - 6.0));
            if (window.x <= 2.0 && window.y <= 2.0 && min(window.x, window.y) > 0.0)
                scene = vec3(1, 0.76, 0.27);
            scene = mix(scene, vec3(1, 0.59, 0.18), 0.26 * exp(-0.09 * dot(window, window)));
        }
        float drift = 8.0 + 2.0 * sin(p.x * 0.084);
        if (p.y <= drift)
            scene = p.y > drift - 2.0 ? vec3(0.88, 0.95, 1) : vec3(0.59, 0.75, 0.91);
        // Let saturated lights shine through the muted landscape.
        float glow = smoothstep(0.45, 0.85, max(scene.r, scene.g) - min(scene.r, scene.b));
        sky = mix(sky, scene, 0.42 + 0.34 * glow);
    }
    float snow = 0.36 * snowfall(uv, 17.0, t * 6.0) + 0.59 * snowfall(uv + 43.0, 31.0, t * 13.0);
    sky = mix(sky, frost, snow);
    vec3 art = pow((sky + 0.055) / 1.055, vec3(2.4));
    vec3 color = readableText(fragCoord, src, bg, art, day);
    fragColor = vec4(mix(src.rgb, color, strength), src.a);
}
