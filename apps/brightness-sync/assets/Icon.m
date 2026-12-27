#import <Cocoa/Cocoa.h>

static NSColor *rgb(int hex) {
    return [NSColor colorWithSRGBRed:((hex >> 16) & 255) / 255.0
                               green:((hex >> 8) & 255) / 255.0
                                blue:(hex & 255) / 255.0 alpha:1];
}

static NSBezierPath *rounded(CGFloat x, CGFloat y, CGFloat w, CGFloat h, CGFloat r) {
    return [NSBezierPath bezierPathWithRoundedRect:NSMakeRect(x, y, w, h) xRadius:r yRadius:r];
}

static void drawIcon(void) {
    NSBezierPath *tile = rounded(100, 100, 824, 824, 190);
    NSGradient *sky = [[NSGradient alloc] initWithColors:@[rgb(0x102445), rgb(0x285bc3), rgb(0x37bfe3)]];
    [sky drawInBezierPath:tile angle:65];
    [rgb(0xffdf83) set];
    for (int i = 0; i <= 6; i++) {
        NSAffineTransform *rotation = [NSAffineTransform transform];
        [rotation translateXBy:512 yBy:558];
        [rotation rotateByDegrees:i * 30];
        [[rotation transformBezierPath:rounded(167, -15, 70, 30, 15)] fill];
    }
    NSBezierPath *sun = [NSBezierPath bezierPathWithOvalInRect:NSMakeRect(390, 436, 244, 244)];
    [[[NSGradient alloc] initWithStartingColor:rgb(0xff904d) endingColor:rgb(0xfff1a4)]
        drawInBezierPath:sun angle:90];
    [rgb(0x143571) set];
    [rounded(212, 270, 600, 245, 52) fill];
    [rgb(0xf2fbff) set];
    [rounded(212, 286, 600, 245, 52) fill];
    [rgb(0x193e82) set];
    for (int row = 0; row < 3; row++) {
        for (int col = 0; col < 8; col++) {
            if (row == 0 && col >= 2 && col <= 5) continue;
            [rounded(249 + 68 * col, 324 + 62 * row, 50, 45, 10) fill];
        }
    }
    [rounded(385, 324, 254, 45, 10) fill];
}

int main(void) {
    for (int size = 16; size <= 512; size *= 2) {
        if (size == 64) continue;
        for (int scale = 1; scale <= 2; scale++) @autoreleasepool {
            int pixels = size * scale;
            NSBitmapImageRep *bitmap = [[NSBitmapImageRep alloc] initWithBitmapDataPlanes:NULL
                pixelsWide:pixels pixelsHigh:pixels bitsPerSample:8 samplesPerPixel:4 hasAlpha:YES
                isPlanar:NO colorSpaceName:NSDeviceRGBColorSpace bytesPerRow:0 bitsPerPixel:0];
            [NSGraphicsContext saveGraphicsState];
            NSGraphicsContext.currentContext = [NSGraphicsContext graphicsContextWithBitmapImageRep:bitmap];
            NSAffineTransform *transform = [NSAffineTransform transform];
            [transform scaleBy:pixels / 1024.0];
            [transform concat];
            drawIcon();
            [NSGraphicsContext restoreGraphicsState];
            NSString *file = [NSString stringWithFormat:@"build/AppIcon.iconset/icon_%dx%d%@.png",
                              size, size, scale == 2 ? @"@2x" : @""];
            NSData *png = [bitmap representationUsingType:NSBitmapImageFileTypePNG properties:@{}];
            if (![png writeToFile:file atomically:YES]) return 1;
        }
    }
    return 0;
}
