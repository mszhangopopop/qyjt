#import "AxsLongScreenshotMatcher.h"
#import "AxsLSMatchResult.h"
#import <CoreGraphics/CoreGraphics.h>
#import <math.h>
#import <stdlib.h>
#import <string.h>

typedef struct {
    uint8_t *data;
    NSInteger width;
    NSInteger height;
} AxsLSGrayImage;

typedef struct {
    NSInteger direction;
    NSInteger offset;
    double sadPerPixel;
    NSInteger sampleCount;
} AxsLSMatchCandidate;

static void AxsLSFreeGrayImage(AxsLSGrayImage *image)
{
    free(image->data);
    image->data = NULL;
}

static void AxsLSExtractGrayImage(UIImage *image, AxsLSGrayImage *outImage)
{
    outImage->data = NULL;
    outImage->width = 0;
    outImage->height = 0;
    if (!image) {
        return;
    }
    CGImageRef cgImage = image.CGImage;
    if (!cgImage) {
        return;
    }
    NSInteger width = (NSInteger)CGImageGetWidth(cgImage);
    NSInteger height = (NSInteger)CGImageGetHeight(cgImage);
    if (width <= 0 || height <= 0) {
        return;
    }
    double factor = 200.0 / (double)width;
    NSInteger targetWidth = (NSInteger)(factor * (double)width);
    if (targetWidth < 2) {
        targetWidth = 1;
    }
    NSInteger targetHeight = (NSInteger)(factor * (double)height);
    if (targetHeight < 2) {
        targetHeight = 1;
    }
    CGColorSpaceRef colorSpace = CGColorSpaceCreateDeviceGray();
    uint8_t *data = malloc((size_t)(targetWidth * targetHeight));
    if (!data) {
        CGColorSpaceRelease(colorSpace);
        return;
    }
    CGContextRef context = CGBitmapContextCreate(data, (size_t)targetWidth, (size_t)targetHeight, 8, (size_t)targetWidth, colorSpace, 0);
    if (!context) {
        free(data);
        CGColorSpaceRelease(colorSpace);
        return;
    }
    CGContextSetInterpolationQuality(context, kCGInterpolationMedium);
    CGContextDrawImage(context, CGRectMake(0, 0, (double)targetWidth, (double)targetHeight), cgImage);
    CGContextRelease(context);
    CGColorSpaceRelease(colorSpace);
    outImage->data = data;
    outImage->width = targetWidth;
    outImage->height = targetHeight;
}

static BOOL AxsLSEvaluateCandidate(NSInteger direction, NSInteger offset, AxsLSGrayImage *current, AxsLSGrayImage *previous, uint8_t *edgeMap, NSInteger minRow, NSInteger maxRow, AxsLSMatchCandidate *outCandidate)
{
    if (outCandidate) {
        outCandidate->direction = 0;
        outCandidate->offset = 0;
        outCandidate->sadPerPixel = 0;
        outCandidate->sampleCount = 0;
    }
    NSInteger overlapRows = maxRow - (minRow + offset);
    NSInteger bandHeight = current->height / 6;
    if (bandHeight < 41) {
        bandHeight = 40;
    }
    if (bandHeight > overlapRows) {
        return NO;
    }
    NSInteger width = current->width;
    NSInteger columnStep = width / 12;
    NSInteger startColumn = columnStep;
    if (startColumn < 2) {
        startColumn = 1;
    }
    NSInteger endColumn = width - 2;
    if (width - columnStep <= width - 2) {
        endColumn = width - columnStep;
    }
    double *scores = malloc(sizeof(double) * 72);
    NSInteger *counts = malloc(sizeof(NSInteger) * 72);
    NSInteger sampleCount = 0;
    NSInteger rowDenominator = overlapRows - 2;
    NSInteger denominator = rowDenominator;
    if (denominator < 2) {
        denominator = 1;
    }
    for (NSInteger sample = 0; sample < 72; sample++) {
        NSInteger relativeRow = (sample * denominator) / 71;
        if (relativeRow > overlapRows - 2) {
            relativeRow = overlapRows - 2;
        }
        NSInteger baseRow = relativeRow + minRow;
        NSInteger currentRow = (direction == 1) ? baseRow : baseRow + offset;
        NSInteger previousRow = (direction == 1) ? baseRow + offset : baseRow;
        double sum = 0;
        NSInteger count = 0;
        if (startColumn <= endColumn) {
            for (NSInteger column = startColumn + 1; column <= endColumn + 1; column += 2) {
                if (edgeMap[currentRow * width + column - 1] != 0 || edgeMap[previousRow * width + column - 1] != 0) {
                    continue;
                }
                uint8_t *currentPixels = current->data + currentRow * width + column;
                uint8_t *previousPixels = previous->data + previousRow * width + column;
                NSInteger currentCenter = currentPixels[-1];
                NSInteger previousCenter = previousPixels[-1];
                NSInteger gradientCurrent = labs(currentCenter - currentPixels[0]) + labs(currentCenter - current->data[(currentRow + 1) * width + column - 1]);
                NSInteger gradientPrevious = labs(previousCenter - previousPixels[0]) + labs(previousCenter - previous->data[(previousRow + 1) * width + column - 1]);
                NSInteger gradient = MAX(gradientCurrent, gradientPrevious);
                if (gradient > 7) {
                    sum += (double)labs(currentCenter - previousCenter);
                    count += 1;
                }
            }
        }
        if (count > 3) {
            scores[sampleCount] = sum / (double)count;
            counts[sampleCount] = count;
            sampleCount += 1;
        }
    }
    BOOL accepted = NO;
    if (sampleCount > 11) {
        for (NSInteger i = 1; i < sampleCount; i++) {
            double score = scores[i];
            NSInteger count = counts[i];
            NSInteger j = i;
            while (j > 0 && scores[j - 1] > score) {
                scores[j] = scores[j - 1];
                counts[j] = counts[j - 1];
                j -= 1;
            }
            scores[j] = score;
            counts[j] = count;
        }
        NSInteger keep = (NSInteger)ceil((double)sampleCount * 0.85);
        if (keep < 13) {
            keep = 12;
        }
        NSInteger totalCount = 0;
        double weightedSum = 0;
        for (NSInteger i = 0; i < keep; i++) {
            totalCount += counts[i];
            weightedSum += (double)counts[i] * scores[i];
        }
        free(scores);
        free(counts);
        if (totalCount >= 48) {
            if (outCandidate) {
                outCandidate->direction = direction;
                outCandidate->offset = offset;
                outCandidate->sadPerPixel = weightedSum / (double)totalCount;
                outCandidate->sampleCount = totalCount;
            }
            accepted = YES;
        }
        return accepted;
    }
    free(scores);
    free(counts);
    return NO;
}

@implementation AxsLongScreenshotMatcher

- (AxsLSMatchResult *)matchCurrentFrame:(UIImage *)currentFrame previousFrame:(UIImage *)previousFrame
{
    AxsLSMatchResult *result = [[AxsLSMatchResult alloc] init];
    result.strategy = @"none";
    result.offset = 0;
    result.confidence = 0;
    result.direction = 0;
    if (!currentFrame || !previousFrame) {
        return result;
    }
    AxsLSGrayImage previousGray;
    AxsLSGrayImage currentGray;
    AxsLSExtractGrayImage(previousFrame, &previousGray);
    AxsLSExtractGrayImage(currentFrame, &currentGray);
    if (!previousGray.data || !currentGray.data || previousGray.width != currentGray.width || previousGray.height != currentGray.height) {
        AxsLSFreeGrayImage(&previousGray);
        AxsLSFreeGrayImage(&currentGray);
        return result;
    }
    NSInteger width = previousGray.width;
    NSInteger height = previousGray.height;
    NSInteger minRow = (NSInteger)((double)height * 0.1);
    NSInteger maxRow = (NSInteger)((double)height * 0.9);
    uint8_t *edgeMap = calloc((size_t)(width * height), 1);
    if (edgeMap && height > 2) {
        for (NSInteger y = 1; y < height - 1; y++) {
            if (width <= 2) {
                break;
            }
            for (NSInteger x = 0; x < width - 2; x++) {
                NSInteger index = x + y * width;
                NSInteger diffA = labs((NSInteger)currentGray.data[index + 1] - (NSInteger)previousGray.data[index + 1]);
                NSInteger diffB = labs((NSInteger)currentGray.data[index + 2] - (NSInteger)previousGray.data[index + 2]);
                NSInteger diffC = labs((NSInteger)currentGray.data[index + width + 1] - (NSInteger)previousGray.data[index + width + 1]);
                NSInteger maxDiff = MAX(MAX(diffA, diffB), diffC);
                if (maxDiff < 5) {
                    edgeMap[index + 1] = 1;
                }
            }
        }
    }
    NSInteger coarseStep = height / 4;
    if (coarseStep < 41) {
        coarseStep = 40;
    }
    NSInteger maxOffset = (maxRow - minRow) - coarseStep;
    if ((NSInteger)((double)height * 0.7) <= maxOffset) {
        maxOffset = (NSInteger)((double)height * 0.7);
    }
    if (maxOffset < 2) {
        maxOffset = 1;
    }
    NSMutableArray<NSValue *> *candidates = [NSMutableArray array];
    AxsLSMatchCandidate candidate;
    for (NSInteger offset = 1; offset <= maxOffset; offset += 3) {
        for (NSInteger direction = 1; direction < 3; direction++) {
            if (AxsLSEvaluateCandidate(direction, offset, &currentGray, &previousGray, edgeMap, minRow, maxRow, &candidate)) {
                [candidates addObject:[NSValue valueWithBytes:&candidate objCType:@encode(AxsLSMatchCandidate)]];
            }
        }
    }
    for (NSInteger targetDirection = 1; targetDirection < 3; targetDirection++) {
        NSInteger bestOffset = -1;
        double bestSAD = DBL_MAX;
        for (NSValue *value in candidates) {
            AxsLSMatchCandidate item;
            [value getValue:&item];
            if (item.direction == targetDirection && item.sadPerPixel < bestSAD) {
                bestOffset = item.offset;
                bestSAD = item.sadPerPixel;
            }
        }
        if (bestOffset >= 0) {
            NSInteger refinedStart = bestOffset;
            if (refinedStart < 8) {
                refinedStart = 7;
            }
            NSInteger refinedEnd = MIN(bestOffset + 6, maxOffset);
            for (NSInteger scan = refinedStart; scan <= refinedEnd + 6; scan++) {
                if (AxsLSEvaluateCandidate(targetDirection, scan - 6, &currentGray, &previousGray, edgeMap, minRow, maxRow, &candidate)) {
                    [candidates addObject:[NSValue valueWithBytes:&candidate objCType:@encode(AxsLSMatchCandidate)]];
                }
            }
        }
    }
    free(edgeMap);
    AxsLSFreeGrayImage(&previousGray);
    AxsLSFreeGrayImage(&currentGray);
    if (candidates.count == 0) {
        result.strategy = @"no-overlap";
        return result;
    }
    NSArray<NSValue *> *sorted = [candidates sortedArrayUsingComparator:^NSComparisonResult(NSValue *obj1, NSValue *obj2) {
        AxsLSMatchCandidate a;
        AxsLSMatchCandidate b;
        [obj1 getValue:&a];
        [obj2 getValue:&b];
        if (fabs(a.sadPerPixel - b.sadPerPixel) >= 0.0001) {
            return a.sadPerPixel < b.sadPerPixel ? NSOrderedAscending : NSOrderedDescending;
        }
        if (a.sampleCount != b.sampleCount) {
            return a.sampleCount > b.sampleCount ? NSOrderedAscending : NSOrderedDescending;
        }
        return NSOrderedSame;
    }];
    AxsLSMatchCandidate best;
    [sorted.firstObject getValue:&best];
    BOOL distinct = YES;
    for (NSValue *value in sorted) {
        AxsLSMatchCandidate item;
        [value getValue:&item];
        if (item.direction == best.direction && labs(item.offset - best.offset) <= 11) {
            continue;
        }
        double margin = item.sadPerPixel - best.sadPerPixel;
        if (margin <= 0) {
            margin = 0;
        }
        distinct = margin >= 1.25;
        break;
    }
    if (best.sadPerPixel <= 4.0) {
        distinct = YES;
    }
    if (best.sadPerPixel > 18.0 || best.sampleCount < 96 || !distinct || best.direction != 1) {
        result.strategy = (best.direction == 2) ? @"bounce-up" : @"ambiguous";
        result.direction = (best.direction == 2) ? 2 : 1;
        double confidence = best.sadPerPixel / -255.0 + 1.0;
        if (confidence <= 0) {
            confidence = 0;
        }
        result.confidence = confidence;
        return result;
    }
    result.offset = (NSInteger)((previousFrame.size.height / (double)height) * (double)best.offset);
    double confidence = best.sadPerPixel / -255.0 + 1.0;
    if (confidence <= 0) {
        confidence = 0;
    }
    result.confidence = confidence;
    result.overlapSADPerPixel = best.sadPerPixel;
    result.direction = 1;
    result.strategy = @"sad-highquality";
    return result;
}

@end
