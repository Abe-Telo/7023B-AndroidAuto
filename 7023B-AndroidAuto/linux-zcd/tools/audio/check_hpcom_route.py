"""Compare an isolated in-memory build variant. Never installs or retains a DTB."""
from pathlib import Path
from tempfile import TemporaryDirectory
from hashlib import sha256
import subprocess
import argparse
from audit_factory_audio import verified, check


def audit(dtb, kernel, tools):
    blob = verified(dtb, "5363cb7e06c15b240ee0179492c27c9e0f6f73eee67c20df9ae42d2db40203ac")
    k = verified(kernel, "dead4795abcbb441db2150fd66a6649adc73c8393a3c02ac2ee5e0a93aa981d3")
    for marker in (b'SND_SOC_DAPM_SUPPLY("HPCOM Protection", SUNIV_CODEC_OM_DACA_CTRL',
                   b'SUNIV_CODEC_OM_DACA_CTRL_HPCOM_CTL, 0x3, 0x3, 0',
                   b'{ "HPCOM", NULL, "HPCOM Protection" }',
                   b'suniv_codec_dvol_scale, -7308, 116, 0'):
        check(marker in k, "kernel control mismatch")
    prop = ["/soc/codec@1c23c00", "allwinner,audio-routing"]
    donor = "Headphone HP Headphone HPCOM Speaker HP MIC Mic".split()
    candidate = donor[:2]+donor[4:]
    with TemporaryDirectory() as d:
        tmp = Path(d)/"compare.dtb"
        tmp.write_bytes(blob)

        def routes():
            return subprocess.check_output([tools/"fdtget","-t","s",tmp,*prop],text=True).split()

        def decoded():
            return subprocess.check_output([tools/"dtc","-q","-I","dtb","-O","dts",tmp])

        check(routes()==donor, "donor mismatch")
        before = decoded()
        subprocess.run([tools/"fdtput","-t","s",tmp,*prop,*candidate],check=True)
        check(routes()==candidate, "candidate mismatch")
        after = decoded()
        before_lines = before.decode().splitlines()
        after_lines = after.decode().splitlines()
        check(len(before_lines)==len(after_lines), "decoded line count")
        changed = [(a, b) for a, b in zip(before_lines, after_lines) if a != b]
        # dtc may emit either comma-separated or NUL-separated routing strings.
        check(len(changed)==1 and "audio-routing" in changed[0][0], "unrelated change")
        check("HPCOM" in changed[0][0] and "HPCOM" not in changed[0][1], "HPCOM remains")
        print("Transient comparison only", sha256(tmp.read_bytes()).hexdigest())
    check(dtb.read_bytes()==blob, "DTB changed")
    print("HPCOM_ROUTE_DIFF_OK")


if __name__=="__main__":
    p=argparse.ArgumentParser(description=__doc__)
    for arg in ("dtb","kernel","tools"):
        p.add_argument(arg,type=Path)
    args=p.parse_args()
    audit(args.dtb,args.kernel,args.tools)
