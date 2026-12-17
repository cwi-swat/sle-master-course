module IDE

/*
 * Import this module in a Rascal terminal and execute `main()`
 * to enable language services in the IDE.
 */

import util::LanguageServer;
import util::Reflective;
import util::IDEServices;
import IO;
import ValueIO;
import List;
import vis::Charts;

import Syntax;
import Compile;
import Check;
import Resolve;
import App;
import Message;
import ParseTree;

// due to a parser bug, the Test language is currently disabled :(
//import util::TestQLParse;


set[LanguageService] myLanguageContributor() = {
    parsing(parser(#start[Form])),
    codeLens(myLenses),
    execution(myCommands),
    analysis(myAnalysis
        , providesHovers = false
        , providesDefinitions = true
        , providesReferences = false
        , providesImplementations = false)
};


// set[LanguageService] testLanguageContributor() = {
//     parsing(parseTestQL()),
//     documentSymbol(testOutliner),
//     codeLens(testLenses),
//     execution(testCommands)
// };


Summary myAnalysis(loc origin, start[Form] input) {
  RefGraph g = resolve(input);
  return summary(origin, messages = {<m.at, m> | Message m <- check(input) }
            , definitions=g.useDef);
}

data Command
  = runQuestionnaire(start[Form] form)
  | compileQuestionnaire(start[Form] form)
  ;


lrel[loc,Command] myLenses(start[Form] input) 
  = [<input.src, runQuestionnaire(input, title="Run...")>,
     <input.src, compileQuestionnaire(input, title="Compile")>];



value myCommands(runQuestionnaire(start[Form] form)) {
    showInteractiveContent(runQL(form));
    return ("result": true);
}

value myCommands(compileQuestionnaire(start[Form] form)) {
    compile(form);
    return ("result": true);
}




void main() {
    PathConfig pcfg = getProjectPathConfig(|project://sle-master-course|, mode=interpreter_external());
    registerLanguage(
        language(
            pcfg,
            "QL",
            {"myql"},
            "IDE",
            "myLanguageContributor"
        )
    );
    // registerLanguage(
    //     language(
    //         pcfg,
    //         "TestQL",
    //         {"testql"},
    //         "IDE",
    //         "testLanguageContributor"
    //     )
    // );
}


