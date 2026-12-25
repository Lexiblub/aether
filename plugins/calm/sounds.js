.pragma library

// How each sound is made, as filters of ffmpeg. All of them start with noise.
// "$" stands for the number of the sound, to keep the names of the parts apart.

/** Two sources that differ a little, one for each ear. */
function wide(noise, filters) {
    return `${noise}[l$];${noise}[r$];[l$][r$]join=inputs=2:channel_layout=stereo${filters ? `,${filters}` : ""}`;
}

const all = [
    { id: "rain", name: "Rain", icon: "rainy", make: `${wide("anoisesrc=c=pink:a=0.8:r=48000", "highpass=f=700,lowpass=f=9000")}[a$];${wide("anoisesrc=c=white:a=1:r=48000", "aeval='if(gt(abs(val(ch)),0.9992),val(ch),0)':c=same,bandpass=f=4200:width_type=o:w=1.5,volume=2.4")}[b$];[a$][b$]amix=inputs=2:normalize=0` },
    { id: "sea", name: "The sea", icon: "waves", make: `${wide("anoisesrc=c=brown:a=0.9:r=48000", "lowpass=f=1300,tremolo=f=0.1:d=0.8")}[a$];${wide("anoisesrc=c=pink:a=0.3:r=48000", "highpass=f=1200,tremolo=f=0.1:d=0.95")}[b$];[a$][b$]amix=inputs=2:normalize=0` },
    { id: "wind", name: "Wind", icon: "air", make: `${wide("anoisesrc=c=brown:a=1:r=48000", "bandpass=f=380:width_type=o:w=1.4,tremolo=f=0.12:d=0.75,volume=2.2")}[a$];${wide("anoisesrc=c=pink:a=0.8:r=48000", "bandpass=f=900:width_type=o:w=0.8,tremolo=f=0.17:d=0.9,volume=0.8")}[b$];[a$][b$]amix=inputs=2:normalize=0` },
    { id: "stream", name: "A stream", icon: "water", make: `${wide("anoisesrc=c=pink:a=0.8:r=48000", "bandpass=f=1500:width_type=o:w=2,tremolo=f=5.3:d=0.25,vibrato=f=3.1:d=0.4")}[a$];${wide("anoisesrc=c=white:a=0.12:r=48000", "highpass=f=3500,tremolo=f=7.7:d=0.5")}[b$];[a$][b$]amix=inputs=2:normalize=0` },
    { id: "fire", name: "A fire", icon: "local_fire_department", make: `${wide("anoisesrc=c=white:a=1:r=48000", "aeval='if(gt(abs(val(ch)),0.99985),val(ch)*3,0)':c=same,bandpass=f=2400:width_type=o:w=2.4,volume=3")}[a$];${wide("anoisesrc=c=brown:a=0.7:r=48000", "lowpass=f=260,tremolo=f=0.6:d=0.4")}[b$];[a$][b$]amix=inputs=2:normalize=0` },
    { id: "night", name: "Crickets", icon: "nights_stay", make: "sine=f=4350:r=48000,tremolo=f=22:d=1,tremolo=f=0.8:d=1,volume=2.2,pan=stereo|c0=0.8*c0|c1=0.3*c0[a$];sine=f=3900:r=48000,tremolo=f=17:d=1,tremolo=f=0.55:d=1,volume=1.8,pan=stereo|c0=0.2*c0|c1=0.8*c0[b$];[a$][b$]amix=inputs=2:normalize=0" },
    { id: "train", name: "A train", icon: "train", make: `${wide("anoisesrc=c=brown:a=0.9:r=48000", "lowpass=f=700,asetnsamples=480,volume='if(lt(mod(t,1.7),0.05)+lt(mod(t+1.45,1.7),0.05),1.7,0.55)':eval=frame")}` },
    { id: "fan", name: "A fan", icon: "mode_fan", make: `${wide("anoisesrc=c=brown:a=0.8:r=48000", "lowpass=f=900,tremolo=f=9:d=0.08")}[a$];sine=f=118:r=48000,volume=0.25,pan=stereo|c0=c0|c1=c0[b$];[a$][b$]amix=inputs=2:normalize=0` },
    { id: "brown", name: "Brown noise", icon: "graphic_eq", make: wide("anoisesrc=c=brown:a=0.8:r=48000") },
    { id: "pink", name: "Pink noise", icon: "graphic_eq", make: wide("anoisesrc=c=pink:a=0.5:r=48000") },
    { id: "white", name: "White noise", icon: "graphic_eq", make: wide("anoisesrc=c=white:a=0.15:r=48000") }
];

/** One graph for all of them. 'parts': [{ make, level: 0..1 }]. 'end' = seconds until it is quiet, 0 = never */
function graph(parts, end) {
    const made = parts.map((p, i) => `${p.make.replace(/\$/g, `${i}`)},volume=${(p.level * p.level).toFixed(4)}[s${i}]`);
    const fade = end ? `afade=t=out:st=0:d=${end}` : "afade=t=in:d=0.7";
    return `${made.join(";")};${parts.map((p, i) => `[s${i}]`).join("")}amix=inputs=${parts.length}:normalize=0,alimiter=limit=0.9:level=0,${fade},asetnsamples=9600`;
}
