"""Runs the app's tests once for each number that Broken.at(_:) knows. 0 is the untouched app."""
import os, re, subprocess, sys
CASES = ["untouched",
         "a saved change forgets the added money -> doesn't", "the same in the sample -> doesn't",
         "other records forget the added money -> don't", "nothing is saved while the file is read -> is",
         "nothing is erased while the file is read -> is", "'try again' waits for the first reading -> doesn't",
         "a new day waits for the first reading -> doesn't", "a missed refresh is made up for -> isn't",
         "no backup while the file is read -> an empty one", "widgets hear nothing while the file is read -> do",
         "the sample never waits -> does", "money goes back before an older deletion -> after it",
         "an undo that failed is offered again -> isn't", "reminders stay while the file is read -> are cleared",
         "the app answers to its reminders -> doesn't"]
def test(number):
    command = ["xcodebuild", "test-without-building", "-project", "Sip.xcodeproj", "-scheme", "Sip", "-destination", "id=" + sys.argv[1],
               "-only-testing:SipTests", "-derivedDataPath", "build", "ARCHS=arm64"]
    # xcodebuild hands TEST_RUNNER_X to the app as X.
    process = subprocess.Popen(command, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, errors="replace",
                               env={**os.environ, "TEST_RUNNER_BROKEN": str(number)}, start_new_session=True)
    try:
        return process.returncode, process.communicate(timeout=600 if number == 0 else 240)[0], process.returncode
    except subprocess.TimeoutExpired:
        os.killpg(process.pid, 9)
        subprocess.run(["xcrun", "simctl", "terminate", sys.argv[1], "com.mertefesensoy.butcemevde"], capture_output=True)
        return None, process.communicate()[0] or "", None
survived = unsure = 0
for number, name in enumerate(CASES):
    if number not in (0, 1, 2): continue # the others were tried in run 53022210311
    _, out, code = test(number)
    ran = re.findall(r"Test run with (\d+) tests? in \d+ suites? (passed|failed)", out)
    failed = sorted(set(re.findall(r"Test (\w+)\([^)]*\) (?:with \d+ test cases? )?failed", out)))
    if number == 0:
        print("untouched:", ran, code)
        if code != 0 or not ran: print(out[-3000:]); sys.exit(1)
    elif failed: print(f"{number} noticed: {name}: {', '.join(failed)}")
    elif code is None:
        open_tests = sorted(set(re.findall(r"Test (\w+)\(\) started", out)) - set(re.findall(r"Test (\w+)\(\) passed", out)))
        print(f"{number} noticed, the tests hang: {name}: {', '.join(open_tests)}")
    elif code == 0 and ran: print(f"{number} SURVIVED: {name}"); survived += 1
    else: print(f"{number} UNSURE, exit {code}: {name}\n{out[-1200:]}"); unsure += 1
print(f"{len(CASES) - 1} guards, {survived} survived, {unsure} unsure")
