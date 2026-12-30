/*
 * OneClick_wrapper.ijm  (excerpt)
 *
 * The parts added around the upstream Syn_Bot macro (Savage, Ramirez, Wang; 12/15/25) to make it one-click:
 *   (1) fixed analysis settings instead of the dialogs,
 *   (2) one folder picker for the whole experiment (region sub-folders),
 *   (3) automatic LIF -> TIFF conversion (Bio-Formats), region/sample naming and Syn_Bot input folder layout.
 * Not a standalone macro: the Syn_Bot analysis code itself (analyzePuncta etc.) is NOT included here.
 * To use, paste (1)-(2) in place of the settings dialogs at the top of Syn_Bot.ijm and append (3) at the end.
 * Upstream Syn_Bot requires the ilastik4ij_Syn_Bot and SynQuantExtra plugins; see its own repository/licence.
 */


// One-click defaults for IHC/Syn_Bot workflow.
// Only manual threshold adjustment remains interactive.
channelType = "2-Channel Colocalization (RG)";
pickChannelsBool = false;

noiseBool = true;
brightBool = false;
subtractNum = 30;
gaussNum = 0.57;

threshType = "Manual";
fromFileBool = false;

roiType = "Whole Image";
redMinPixel = 4;
redMaxString = "Infinity";
greenMinPixel = 4;
greenMaxString = "Infinity";
blueMinPixel = 4;
blueMaxString = "Infinity";

analysisType = "Circular-approximation";
rotateControlBool = false;

inputDir = getDirectory("Choose experiment folder containing region folders with LIF/TIFF images");
runRoot = inputDir + "SynBot_AutoRun" + File.separator;
dirSource = runRoot + "Input" + File.separator;

File.makeDirectory(runRoot);
File.makeDirectory(dirSource);

autoPreparedCount = 0;
initialRegionName = "";
if (autoFolderContainsImages(inputDir) == true) {
	initialRegionName = autoGetLastFolderName(inputDir);
}
print("Selected input folder: " + inputDir);
if (initialRegionName == "") {
	print("Input mode: experiment folder with region subfolders.");
}
else {
	print("Input mode: single region folder. Region = " + initialRegionName);
}
autoPrepareFolder(inputDir, dirSource, initialRegionName);

if (autoPreparedCount == 0) {
	exit("No LIF or TIFF images were found in the selected folder.");
}

print("Prepared " + autoPreparedCount + " image(s) for Syn_Bot.");
print("Prepared Syn_Bot input folder: " + dirSource);
//Not included


// ---------------- (3) helper functions appended at the end of the macro ----------------
function autoPrepareFolder(srcDir, readyRoot, regionName) {
    list = getFileList(srcDir);

    for (autoI = 0; autoI < list.length; autoI++) {
        item = list[autoI];

        if (endsWith(item, "/")) {
            folderName = substring(item, 0, lengthOf(item) - 1);
            lowerFolder = toLowerCase(folderName);

            if (autoSkipFolder(lowerFolder) == false) {
                nextRegion = autoNextRegionName(regionName, folderName);
                autoPrepareFolder(srcDir + item, readyRoot, nextRegion);
            }
        }
        else if (autoIsTiff(item) == true || autoIsLif(item) == true) {
            autoPreparedCount++;
            sourcePath = srcDir + item;
            base = File.getNameWithoutExtension(sourcePath);

            baseParts = split(base, "_");
            if (baseParts.length > 0) {
                sampleId = baseParts[0];
            }
            else {
                sampleId = "Sample" + autoZeroPad(autoPreparedCount);
            }
            if (regionName == "") {
                sampleName = sampleId;
            }
            else {
                sampleName = regionName + "_" + sampleId;
            }
            sampleName = autoSanitizeName(sampleName);
            print("Preparing sample folder: " + sampleName);
            sampleDir = readyRoot + sampleName + File.separator;
            File.makeDirectory(sampleDir);

            if (autoIsLif(item)) {
                autoConvertLifToTiff(sourcePath, sampleDir, sampleName);
            }
            else {
                ext = autoGetExtension(item);
                cleanBase = autoSanitizeName(base);
                targetName = sampleName + "_" + cleanBase + ext;
                File.copy(sourcePath, sampleDir + targetName);
            }
        }
    }
}

function autoFolderContainsImages(srcDir) {
    list = getFileList(srcDir);

    for (autoC = 0; autoC < list.length; autoC++) {
        item = list[autoC];
        if (endsWith(item, "/") == false) {
            if (autoIsTiff(item) == true || autoIsLif(item) == true) {
                return true;
            }
        }
    }
    return false;
}

function autoGetLastFolderName(path) {
    cleanPath = replace(path, "\\", "/");
    if (endsWith(cleanPath, "/")) {
        cleanPath = substring(cleanPath, 0, lengthOf(cleanPath) - 1);
    }
    parts = split(cleanPath, "/");
    if (parts.length == 0) {
        return "";
    }
    return autoSanitizeName(parts[parts.length - 1]);
}

function autoSkipFolder(lowerFolder) {
    if (lowerFolder == "synbot_autorun") return true;
    if (lowerFolder == "tiff for synbot") return true;
    if (lowerFolder == "output") return true;
    if (lowerFolder == "corrected") return true;
    if (endsWith(lowerFolder, "output")) return true;
    if (endsWith(lowerFolder, "corrected")) return true;
    return false;
}

function autoNextRegionName(currentRegion, folderName) {
    cleanFolder = autoSanitizeName(folderName);

    if (currentRegion == "") {
        return cleanFolder;
    }
    return autoSanitizeName(currentRegion + "_" + cleanFolder);
}

function autoIsTiff(name) {
    lower = toLowerCase(name);
    if (endsWith(lower, ".tif")) return true;
    if (endsWith(lower, ".tiff")) return true;
    return false;
}

function autoIsLif(name) {
    lower = toLowerCase(name);
    return endsWith(lower, ".lif");
}

function autoGetExtension(name) {
    lower = toLowerCase(name);
    if (endsWith(lower, ".tiff")) {
        return ".tiff";
    }
    return ".tif";
}

function autoBuildSampleName(base, regionName, fallbackNumber) {
    clean = autoSanitizeName(base);
    parts = split(clean, "_");
    sampleId = "";

    if (parts.length > 0) {
        sampleId = parts[0];
    }
    if (sampleId == "") {
        sampleId = "Sample" + autoZeroPad(fallbackNumber);
    }

    if (regionName != "") {
        return autoSanitizeName(regionName + "_" + sampleId);
    }
    return autoSanitizeName(sampleId);
}

function autoConvertLifToTiff(lifPath, sampleDir, sampleName) {
    print("Converting LIF: " + lifPath);
    run("Bio-Formats Macro Extensions");
    Ext.setId(lifPath);
    Ext.getSeriesCount(seriesCount);

    for (autoSeries = 0; autoSeries < seriesCount; autoSeries++) {
        seriesOption = "series_" + d2s(autoSeries + 1, 0);
        run("Bio-Formats Importer", "open=[" + lifPath + "] color_mode=Composite rois_import=[ROI manager] view=Hyperstack stack_order=XYCZT " + seriesOption);
        outputName = sampleName + "_series_" + autoZeroPad(autoSeries + 1) + ".tif";
        saveAs("tiff", sampleDir + outputName);
        run("Close All");
    }
}

function autoSanitizeName(name) {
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

function autoZeroPad(n) {
    s = d2s(n, 0);
    if (n < 10) {
        return "00" + s;
    }
    if (n < 100) {
        return "0" + s;
    }
    return s;
}
