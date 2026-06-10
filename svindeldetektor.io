 // ----------------------
// PIN-DEFINISJONER
// ----------------------


int redpin = 11;
int greenpin = 10;
int bluepin = 9;


const int piezoPin = 4;   // Gir lyd ved besvarelse


// Magnetsensorene
const int svindelPin = 6;       // Hall-effect sensor brukes her
const int ikkeSvindelPin = 5;   // Reed-switch sensor brukes her


// Forteller hvilket kort vi er på der 0 = kort 1 og 9 = kort 10
int spmIndex = 0;


// ----------------------
// STATUS / FASIT
// ----------------------


// Dette er de tre mulige tilstandene et svar kan ha
// Tallene viser verdien enum-en får automatisk
enum SkanneStatus {
  IKKE_SCANNET,   // 0 - venter svar
  SVINDEL,        // 1 - "svindel"
  IKKE_SVINDEL    // 2 - "ikke svindel"
};


// Liste over riktig svar for hvert av kortene
// Rekkefølgen må stemme med rekkefølgen på de fysiske kortene
const SkanneStatus korrekteSvar[] = {
  SVINDEL,         // KORT 1
  SVINDEL,         // KORT 2
  IKKE_SVINDEL,    // KORT 3
  IKKE_SVINDEL,    // KORT 4
  IKKE_SVINDEL,    // KORT 5
  SVINDEL,         // KORT 6
  SVINDEL,	    	// KORT 7
  SVINDEL,         // KORT 8
  IKKE_SVINDEL,    // KORT 9
  SVINDEL          // KORT 10
};


const int antallKort = 10;


SkanneStatus svar = IKKE_SCANNET;


// Dette kjøres en gang ved oppstart
void setup() {
  Serial.begin(9600);  


  // LED-pinnene er utganger
  pinMode(redpin, OUTPUT);
  pinMode(greenpin, OUTPUT);
  pinMode(bluepin, OUTPUT);


  // Piezo er også utgang
  pinMode(piezoPin, OUTPUT);


  // Sensorene er innganger
  pinMode(svindelPin, INPUT);
  pinMode(ikkeSvindelPin, INPUT);


  // Starter med hvit lys som indikasjon på at spillet er klar
  visHvit();
}


void loop() {


  skrivTilMonitor();  //Skriver status til Serial Monitor hver runde


  // Velger hva som skjer ut fra brukerens svar
  switch (svar) {


    case IKKE_SCANNET:
      visHvit();
      sjekkSensorer();  // Leser av sensorene for å se om noen har svart
      break;


    case SVINDEL:
      behandleSvar(SVINDEL);  // Brukeren svarte "svindel"
      break;


    case IKKE_SVINDEL:
      behandleSvar(IKKE_SVINDEL); // Brukeren svarte "ikke svindel"
      break;


    default:
      svar = IKKE_SCANNET;    // Sikkerhetsnett: ukjent verdi -> nullstill
      break;
  }


  delay(100);   // Liten pause så loopen ikke kjører for fort
}


// ----------------------
// HOVEDLOGIKK
// ----------------------


void behandleSvar(SkanneStatus valgtSvar) {


  // Er vi på det siste kortet?
  bool sisteKort = (spmIndex == antallKort - 1);


  // Sammenligner brukerens svar med fasiten for dette kortet
  if (korrekteSvar[spmIndex] == valgtSvar) {


    korrektSvar();      // Riktig svar gir grønt lys


    if (sisteKort) {
      // På siste kort spilles det seierslyd,
      // som tegn på at spillet er over
      ferdigBuzz();    
      delay(3000);    
    } else {
      riktigBuzz();
      delay(2000);
    }
    // Gå videre til neste kort
    nesteKort();


  } else {


    feilSvar();   // Feil svar gir rødt lys
    feilBuzz();   // I tillegg til feil lyd
    delay(2000);


    // Viktig:
    // Ved feil svar går vi IKKE til neste kort.
    // Brukeren må prøve samme kort igjen.
  }


  ventTilKortErFjernet();   // Venter til kortet løftes vekk fra sensoren


  visHvit();                // Tilbake til hvit lys
  svar = IKKE_SCANNET;      // Klar for nytt svar
}


// ----------------------
// SENSORFUNKSJONER
// ----------------------


void sjekkSensorer() {
  // Leser en av sensorene
  int svindel = digitalRead(svindelPin);
  int ikkeSvindel = digitalRead(ikkeSvindelPin);


  // Hvis BEGGE er aktive samtidig er det en feiltilstand
  if (svindel == HIGH && ikkeSvindel == HIGH) {
    beggeSensorerAktivert();
    return;
  }


  if (svindel == HIGH) {
    svar = SVINDEL;         // Bare "svindel" aktiv -> sett svaret
  }


  if (ikkeSvindel == HIGH) {
    svar = IKKE_SVINDEL;   // Bare "ikke svindel" aktiv -> sett svaret
  }
}


// Venter/blokkerer helt til begge sensorene er LOW = kortet er fjernet
// Hindrer at samme kort registreres flere ganger
void ventTilKortErFjernet() {


  while (digitalRead(svindelPin) == HIGH || digitalRead(ikkeSvindelPin) == HIGH) {
    Serial.println("Fjern kortet fra sensoren...");
    delay(100);
  }
}


// Håndterer feiltilstanden der begge sensorene gir utslag samtidig
void beggeSensorerAktivert() {


  Serial.println("FEIL: Begge sensorene er aktivert samtidig.");


  visFeil();      // Viser rødt lys


  // Gir to korte, lave pip som "feil"-signal
  tone(piezoPin, 200, 150);
  delay(200);
  tone(piezoPin, 200, 150);
  delay(200);
  noTone(piezoPin);


  ventTilKortErFjernet();


  visHvit();          // Tilbake til klar-tilstand
  svar = IKKE_SCANNET;
}


// ----------------------
// LED-FUNKSJONER
// NB: Hvis fargene blir feil, endre bare disse fire funksjonene.
// ----------------------


void visHvit() {
  setColor(255, 255, 255);    // Rød + grønn + blå = hvit
}


void korrektSvar() {
  visGront();                 // Riktig svar -> viser grønn lys
}


void feilSvar() {             // Feil svar -> viser rødt lys
  visFeil();
}


void visGront() {
  setColor(0, 255, 0);
}


void visFeil() {
  setColor(255, 0, 0);
}
// Setter fargen på RGB LED-en. Verdier 0 (av) til 255 (full styrke)
void setColor(int redValue, int greenValue, int blueValue) {
  analogWrite(redpin, redValue);
  analogWrite(greenpin, greenValue);
  analogWrite(bluepin, blueValue);
}


// ----------------------
// LYD: RIKTIG (kort, lys "pling-pling-pling" oppover)
// ----------------------


void riktigBuzz() {


  tone(piezoPin, 1047, 80);     // Tone 1 (høy C)
  delay(100);


  tone(piezoPin, 1319, 80);     // Tone 2 (E)
  delay(100);


  tone(piezoPin, 2093, 180);    // Tone 3 (enda høyere C)
  delay(220);


  noTone(piezoPin);             // Slå av lyden
}


// ----------------------
// LYD: FEIL (to fallende toner)
// ----------------------


void feilBuzz() {


  tone(piezoPin, 400, 200);     // Første tone
  delay(250);


  tone(piezoPin, 250, 300);     // Andre, lavere tone
  delay(350);


  noTone(piezoPin);
}


// ----------------------
// LYD: FERDIG / WINNER SOUND (lang seiersmelodi - hele lista klar)
// ----------------------


void ferdigBuzz() {


  tone(piezoPin, 523, 120);   // C
  delay(150);


  tone(piezoPin, 659, 120);   // E
  delay(150);


  tone(piezoPin, 784, 120);   // G
  delay(150);


  tone(piezoPin, 1047, 180);  // høy C
  delay(220);


  tone(piezoPin, 784, 120);   // G
  delay(150);


  tone(piezoPin, 1047, 400);  // høy C (lang avslutning)
  delay(450);


  noTone(piezoPin);
}


// ----------------------
// GÅ TIL NESTE KORT
// ----------------------


void nesteKort() {


  spmIndex++;        // Øk telleren med 1


  if (spmIndex >= antallKort) {
    spmIndex = 0;  
  }
}


// ----------------------
// SERIAL MONITOR - skriver ut status for feilsøking
// ----------------------


void skrivTilMonitor() {


  Serial.print("Kort: ");
  Serial.print(spmIndex + 1); // +1 for å vise kortnummer (1-10) i stedet for indedks


  Serial.print(" | spmIndex: ");
  Serial.print(spmIndex);   // Selve indeksen (0-9)


  Serial.print(" | svindelPin: ");
  Serial.print(digitalRead(svindelPin));  // Nåværende tilstand på sensoren


  Serial.print(" | ikkeSvindelPin: ");
  Serial.print(digitalRead(ikkeSvindelPin));


  Serial.print(" | svar: ");
  Serial.println(svar);   // Nåværende svar-tilstand (0/1/2)
}



