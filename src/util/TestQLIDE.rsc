module util::TestQLIDE

import util::TestQL;
import ParseTree;
import Message;

import util::LanguageServer;
import util::Reflective;
import util::IDEServices;
import IO;
import ValueIO;
import vis::Charts;

set[LanguageService] testLanguageContributor() = {
    parsing(parseTestQL()),
    documentSymbol(testOutliner),
    codeLens(testLenses),
    execution(testCommands)
};



Tree (str input, loc origin) parseTestQL() = parser(#start[Tests]);

data Command
  = runTestSuite(start[Tests] tests)
  | runSingleTest(Test theTest)
  | showCoverage(start[Tests] tests);


lrel[loc,Command] testLenses(start[Tests] input) 
    = [<input.src, runTestSuite(input, title="Run tests (<countTests(input)>)")>,
       <input.src, showCoverage(input, title="Show coverage")>]
    + [<t.src, runSingleTest(t, title="Run this test")> | Section s <- input.top.sections, Test t <- s.tests ];

int countTests(start[Tests] tests) = ( 0 | it + 1 | /Test _ := tests );

value testCommands(runTestSuite(start[Tests] tests)) {
    set[Message] msgs = runTests(tests);
    registerDiagnostics([ m | Message m <- msgs]);
    return ("result": true);
}

value testCommands(showCoverage(start[Tests] tests)) {
    loc covFile = tests.src.top[extension="cov"];
    if (!exists(covFile)) { // todo: check for out-of-date, not just non-existence
        runTests(tests);
    }
    map[str,int] covdist = readTextValueFile(#map[str,int], covFile);
    lrel[str,int] lst = [ <k, covdist[k]> | k <- covdist];
    lst = sort(lst, bool(tuple[str,int] x, tuple[str,int] y) { return x[1] > y[1]; });
    showInteractiveContent(barChart(lst, title="Syntax Coverage for <tests.src.file>"));
    return ("result": true);
}

value testCommands(runSingleTest(Test t)) {
    set[Message] msgs = runTest(t, extractSpec(t));
    // this is ugly; it depends on the success message in runTests
    // so as to avoid making the HTML output red if "success" is the only message.
    if (msgs == {}) {
        msgs += {info("success", t.name.src)};
    }
    registerDiagnostics([ m | Message m <- msgs]);
    return ("result": true);
}

list[DocumentSymbol] testOutliner(start[Tests] input) 
  = [symbol("<s.title>"[1..-1], \module(), input.src,
        children=[ symbol("<t.name>"[1..-1], \class(), t.src) | Test t <- s.tests ])
        | Section s <- input.top.sections ];

void main() {
    PathConfig pcfg = getProjectPathConfig(|project://sle-master-course|, mode=interpreter_external());
    registerLanguage(
        language(
            pcfg,
            "TestQL",
            {"testql"},
            "IDE",
            "testLanguageContributor"
        )
    );
}


