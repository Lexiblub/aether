import Quickshell
import Quickshell.Io
import QtQuick
import qs.services

/** Adds to what the launcher offers for a file. */
Scope {
    id: root

    readonly property list<var> kinds: [
        { ends: "png jpg jpeg webp avif jxl heic bmp tiff svg", ways: [["jpg", "As JPG", "image"], ["png", "As PNG", "image"], ["webp", "As WebP", "image"], ["half", "Half as large", "photo_size_select_small"], ["clean", "Without place, time and camera", "location_off"], ["picture-pdf", "As PDF", "picture_as_pdf"]] },
        { ends: "mp4 mkv webm mov avi m4v ts", ways: [["mp4", "As MP4 that plays everywhere", "movie"], ["small", "Smaller, for sending", "compress"], ["gif", "As GIF", "gif_box"], ["mp3", "Only the sound", "music_note"]] },
        { ends: "gif", ways: [["mp4", "As video", "movie"], ["png", "As PNG", "image"]] },
        { ends: "flac wav m4a ogg opus aac mp3 wma", ways: [["mp3", "As MP3", "music_note"], ["opus", "Small, as Opus", "compress"]] },
        { ends: "odt docx doc rtf odp pptx ppt ods xlsx xls", ways: [["office-pdf", "As PDF", "picture_as_pdf"]] },
        { ends: "pdf", ways: [["pdf-text", "Only the text", "article"], ["pdf-pictures", "Pages as pictures", "image"]] },
        { ends: "zip tar gz xz zst bz2 7z rar tgz iso", ways: [["unpack", "Unpack it here", "folder_zip"]] }
    ]

    function forFile(path: string): var {
        const end = path.split(".").pop().toLowerCase();
        const kind = path.endsWith("/") ? { ways: [["zip", "As ZIP", "folder_zip"]] } : kinds.find(k => k.ends.split(" ").includes(end)) ?? { ways: [["zip", "As ZIP", "folder_zip"]] };
        return kind.ways.filter(w => w[0] !== end && !(w[0] === "jpg" && end === "jpeg")).map(w => ({ name: w[1], desc: "A new file next to it", symbol: w[2], run: () => start(w[0], path.replace(/\/$/, "")) }));
    }

    function start(how: string, path: string): void {
        Indicator.say("transform", "Converting…");
        job.createObject(root, { how, path });
    }

    Component {
        id: job

        Process {
            id: process
            property string how
            property string path
            property string made: ""

            running: true
            command: [Plugins.path("convert", "convert.sh"), how, path]
            stdout: StdioCollector {
                onStreamFinished: process.made = text.trim()
            }
            stderr: StdioCollector {
                id: trouble
            }
            onExited: code => {
                teller.createObject(root, { made: code === 0 ? made : "", text: code === 0 ? made.split("/").pop() : trouble.text.trim().split("\n").pop() || "The program for it failed" });
                destroy();
            }
        }
    }

    Component {
        id: teller

        Process {
            id: note
            property string made
            property string text
            running: true
            command: ["timeout", "10m", "notify-send", "--app-name=Convert", `--icon=${made ? "document-save" : "dialog-error"}`, ...(made ? ["--action=show=Show it", "--action=open=Open it"] : []), "--", made ? "Converted" : "Could not convert it", text]
            stdout: StdioCollector {
                onStreamFinished: {
                    if (text.trim() === "show")
                        Capture.showInFolder(note.made);
                    else if (text.trim() === "open")
                        Apps.openWith(note.made);
                }
            }
            onExited: destroy()
        }
    }
}
