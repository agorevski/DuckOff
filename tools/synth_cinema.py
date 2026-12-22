"""Regenerate arena stings offline with FFmpeg (including its Flite filter)."""

from pathlib import Path
from subprocess import run

OUT = Path(__file__).resolve().parents[1] / "assets/audio"


def render(name, source, filters):
    run(
        [
            "ffmpeg", "-v", "error", "-nostdin", "-y", "-f", "lavfi", "-i", source,
            "-af", filters, "-ar", "22050", "-ac", "1", str(OUT / (name + ".wav")),
        ],
        check=True,
    )


if __name__ == "__main__":
    # Raise the mascot's register and thicken the stadium echo with each tier.
    calls = [
        ("double_bill", "Double bill!"),
        ("quack_attack", "Quack attack!"),
        ("bread_alert", "Red alert! Out of bread!"),
        ("pond_panic", "Somebody call the pond police!"),
        ("duck_orbit", "We have ducks in orbit!"),
    ]
    for tier, (name, line) in enumerate(calls):
        render(
            name,
            f"flite=text='{line}':voice=rms",
            f"asetrate={16320 + tier * 1080},aresample=22050,"
            "silenceremove=start_periods=1:start_threshold=-48dB:start_silence=0.025,"
            "highpass=f=130,acompressor=threshold=0.08:ratio=4:attack=4:makeup=6,"
            f"aecho=0.85:0.8:72|154:0.18|{0.06 + tier * 0.04},alimiter=limit=0.88:level=0",
        )

    render(
        "thunder_roll",
        "anoisesrc=color=pink:seed=137:d=1.7",
        "highpass=f=55,lowpass=f=360,volume=4,afade=t=in:d=0.018,"
        "afade=t=out:st=0.06:d=1.64,aecho=0.9:0.8:177|450:0.6|0.35,alimiter=level=0",
    )
