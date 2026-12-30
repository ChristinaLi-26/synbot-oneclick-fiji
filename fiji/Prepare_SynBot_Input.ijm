/*
 * Prepare_SynBot_Input.ijm
 *
 * Pick an experiment folder containing region folders with LIF/TIFF images.
 * This macro creates a clean SynBot_AutoRun/Input folder and copies/converts
 * images into Syn_Bot-friendly region/sample subfolders.
 *
 * Naming rule for your current folder structure:
 *   - the parent region folder is used as region/group, e.g. CA1
 *   - the LIF filename prefix like S1S2 is used as sample/replicate
 *   - output sample folders become CA1_S1S2, CA1_S3S6, etc.
 *
 * LIF files are converted to TIFF by Bio-Formats before Syn_Bot analysis.
 */

inputDir = getDirectory("Choose experiment folder containing region folders with LIF/TIFF images");
runRoot = inputDir + "SynBot_AutoRun" + File.separator;
readyRoot = runRoot + "Input" + File.separator;

File.makeDirectory(runRoot);
File.makeDirectory(readyRoot);

globalCount = 0;
initialRegionName = "";
if (folderContainsImages(inputDir) == true) {
    initialRegionName = getLastFolderName(inputDir);
}
print("Selected input folder: " + inputDir);
if (initialRegionName == "") {
    print("Input mode: experiment folder with region subfolders.");
}
else {
    print("Input mode: single region folder. Region = " + initialRegionName);
}
prepareFolder(inputDir, readyRoot, initialRegionName);

print("Prepared " + globalCount + " LIF/TIFF file(s).");
print("Syn_Bot input folder:");
print(readyRoot);
waitForUser("Input folder prepared for Syn_Bot:\n" + readyRoot);

function prepareFolder(srcDir, readyRoot, regionName) {
    list = getFileList(srcDir);

    for (i = 0; i < list.length; i++) {
        item = list[i];

        if (endsWith(item, "/")) {
            folderName = substring(item, 0, lengthOf(item) - 1);
            lowerFolder = toLowerCase(folderName);

            if (skipFolder(lowerFolder) == false) {
                nextRegion = nextRegionName(regionName, folderName);
                prepareFolder(srcDir + item, readyRoot, nextRegion);
            }
            continue;
        }

        if (isTiff(item) == false && isLif(item) == false) {
            continue;
        }

        globalCount++;
        sourcePath = srcDir + item;
        base = File.getNameWithoutExtension(sourcePath);

        baseParts = split(base, "_");
        if (baseParts.length > 0) {
            sampleId = baseParts[0];
        }
        else {
            sampleId = "Sample" + zeroPad(globalCount);
        }
        if (regionName == "") {
            sampleName = sampleId;
        }
        else {
            sampleName = regionName + "_" + sampleId;
        }
        sampleName = sanitizeName(sampleName);
        print("Preparing sample folder: " + sampleName);
        sampleDir = readyRoot + sampleName + File.separator;
        File.makeDirectory(sampleDir);

        if (isLif(item)) {
            convertLifToTiff(sourcePath, sampleDir, sampleName);
        }
        else {
            ext = getExtension(item);
            cleanBase = sanitizeName(base);
            targetName = sampleName + "_" + cleanBase + ext;
            File.copy(sourcePath, sampleDir + targetName);
        }
    }
}

function folderContainsImages(srcDir) {
    list = getFileList(srcDir);

    for (c = 0; c < list.length; c++) {
        item = list[c];
        if (endsWith(item, "/") == false) {
            if (isTiff(item) == true || isLif(item) == true) {
                return true;
            }
        }
    }
    return false;
}

function getLastFolderName(path) {
    cleanPath = replace(path, "\\", "/");
    if (endsWith(cleanPath, "/")) {
        cleanPath = substring(cleanPath, 0, lengthOf(cleanPath) - 1);
    }
    parts = split(cleanPath, "/");
    if (parts.length == 0) {
        return "";
    }
    return sanitizeName(parts[parts.length - 1]);
}

function skipFolder(lowerFolder) {
    if (lowerFolder == "synbot_autorun") return true;
    if (lowerFolder == "tiff for synbot") return true;
    if (lowerFolder == "output") return true;
    if (lowerFolder == "corrected") return true;
    if (endsWith(lowerFolder, "output")) return true;
    if (endsWith(lowerFolder, "corrected")) return true;
    return false;
}

function nextRegionName(currentRegion, folderName) {
    cleanFolder = sanitizeName(folderName);

    if (currentRegion == "") {
        return cleanFolder;
    }
    return sanitizeName(currentRegion + "_" + cleanFolder);
}

function isTiff(name) {
    lower = toLowerCase(name);
    if (endsWith(lower, ".tif")) return true;
    if (endsWith(lower, ".tiff")) return true;
    return false;
}

function isLif(name) {
    lower = toLowerCase(name);
    return endsWith(lower, ".lif");
}

function getExtension(name) {
    lower = toLowerCase(name);
    if (endsWith(lower, ".tiff")) {
        return ".tiff";
    }
    return ".tif";
}

function buildSampleName(base, regionName, fallbackNumber) {
    clean = sanitizeName(base);
    parts = split(clean, "_");
    sampleId = "";

    if (parts.length > 0) {
        sampleId = parts[0];
    }
    if (sampleId == "") {
        sampleId = "Sample" + zeroPad(fallbackNumber);
    }

    if (regionName != "") {
        return sanitizeName(regionName + "_" + sampleId);
    }
    return sanitizeName(sampleId);
}

function convertLifToTiff(lifPath, sampleDir, sampleName) {
    print("Converting LIF: " + lifPath);
    run("Bio-Formats Macro Extensions");
    Ext.setId(lifPath);
    Ext.getSeriesCount(seriesCount);

    for (series = 0; series < seriesCount; series++) {
        seriesOption = "series_" + d2s(series + 1, 0);
        run("Bio-Formats Importer", "open=[" + lifPath + "] color_mode=Composite rois_import=[ROI manager] view=Hyperstack stack_order=XYCZT " + seriesOption);
        outputName = sampleName + "_series_" + zeroPad(series + 1) + ".tif";
        saveAs("tiff", sampleDir + outputName);
        run("Close All");
    }
}

function sanitizeName(name) {
    clean = name;
    clean = replace(clean, " ", "_");
    clean = replace(clean, ".", "_");
    clean = replace(clean, "-", "_");
    clean = replace(clean, "(", "_");
    clean = replace(clean, ")", "_");
    clean = replace(clean, "[", "_");
    clean = replace(clean, "]", "_");
    clean = replace(clean, "{", "_");
    clean = replace(clean, "}", "_");
    clean = replace(clean, ",", "_");
    clean = replace(clean, ";", "_");
    clean = replace(clean, ":", "_");
    clean = replace(clean, "'", "_");
    clean = replace(clean, "\"", "_");
    clean = replace(clean, "/", "_");
    clean = replace(clean, "\\", "_");

    while (indexOf(clean, "__") >= 0) {
        clean = replace(clean, "__", "_");
    }

    if (startsWith(clean, "_")) {
        clean = substring(clean, 1, lengthOf(clean));
    }
    if (endsWith(clean, "_")) {
        clean = substring(clean, 0, lengthOf(clean) - 1);
    }
    if (clean == "") {
        clean = "Sample";
    }
    return clean;
}

function zeroPad(n) {
    s = d2s(n, 0);
    if (n < 10) {
        return "00" + s;
    }
    if (n < 100) {
        return "0" + s;
    }
    return s;
}
