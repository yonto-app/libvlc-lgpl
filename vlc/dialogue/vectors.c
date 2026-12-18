// The dialogue filter's C (tools/vlc/0207, dialogue_dsp.c) against contracts/dialogue-v2.json, the cases DialogueFilter in
// :core is held to as well, so the two can't drift: each case's input through the filter, its changes applied from their
// frames, within the file's tolerance. Prints each case and exits 1 when any is off. Built and run by DialogueFilterCTest.
//
//   vectors <dialogue-v2.json>
#include <math.h>
#include <stdbool.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "dialogue_dsp.h"

typedef enum { NUL, BOOL, NUMBER, STRING, ARRAY, OBJECT } kind_t;

typedef struct value {
    kind_t kind;
    double number;
    char *string;
    struct value *items;
    char **keys;
    size_t count;
} value_t;

static const char *at;

static void fail(const char *what) {
    fprintf(stderr, "dialogue-v2.json: %s at \"%.20s\"\n", what, at);
    exit(2);
}

static void skip(void) {
    while (*at == ' ' || *at == '\n' || *at == '\r' || *at == '\t') at++;
}

static char *parse_string(void) {
    if (*at != '"') fail("a string expected");
    const char *start = ++at;
    while (*at != '"') {
        if (!*at) fail("an unterminated string");
        at += *at == '\\' ? 2 : 1;
    }
    char *s = strndup(start, (size_t)(at - start));
    at++;
    return s;
}

static value_t parse(void) {
    value_t v = {0};
    skip();
    if (*at == '{' || *at == '[') {
        bool object = *at == '{';
        char close = object ? '}' : ']';
        v.kind = object ? OBJECT : ARRAY;
        at++;
        skip();
        size_t room = 0;
        while (*at != close) {
            if (v.count == room) {
                room = room ? room * 2 : 8;
                v.items = realloc(v.items, room * sizeof *v.items);
                if (object) v.keys = realloc(v.keys, room * sizeof *v.keys);
            }
            if (object) {
                skip();
                v.keys[v.count] = parse_string();
                skip();
                if (*at++ != ':') fail("a colon expected");
            }
            v.items[v.count++] = parse();
            skip();
            if (*at == ',') at++;
            else if (*at != close) fail("a comma expected");
            skip();
        }
        at++;
    } else if (*at == '"') {
        v.kind = STRING;
        v.string = parse_string();
    } else if (!strncmp(at, "null", 4)) {
        v.kind = NUL;
        at += 4;
    } else if (!strncmp(at, "true", 4) || !strncmp(at, "false", 5)) {
        v.kind = BOOL;
        v.number = *at == 't';
        at += *at == 't' ? 4 : 5;
    } else {
        char *end;
        v.kind = NUMBER;
        v.number = strtod(at, &end);
        if (end == at) fail("a value expected");
        at = end;
    }
    return v;
}

static const value_t *field(const value_t *object, const char *key) {
    for (size_t i = 0; i < object->count; i++)
        if (!strcmp(object->keys[i], key)) return &object->items[i];
    fprintf(stderr, "dialogue-v2.json: a case has no %s\n", key);
    exit(2);
}

static enum dialogue_boost boost_named(const char *name) {
    if (!strcmp(name, "OFF")) return DIALOGUE_BOOST_OFF;
    if (!strcmp(name, "LOW")) return DIALOGUE_BOOST_LOW;
    if (!strcmp(name, "HIGH")) return DIALOGUE_BOOST_HIGH;
    fprintf(stderr, "dialogue-v2.json: no Voice boost %s\n", name);
    exit(2);
}

static int to_sample(float x) {
    long s = lroundf(x * 32768.0f);
    return s < -32768 ? -32768 : s > 32767 ? 32767 : (int)s;
}

// The case's worst difference from its output, in 16-bit steps.
static int run(const value_t *c) {
    unsigned rate = (unsigned)field(c, "sampleRate")->number;
    unsigned channels = (unsigned)field(c, "channels")->number;
    const value_t *centre = field(c, "centre");
    const value_t *changes = field(c, "changes");
    const value_t *input = field(c, "input");
    const value_t *output = field(c, "output");
    if (input->count != output->count || input->count % channels) {
        fprintf(stderr, "dialogue-v2.json: a case's input and output differ in size\n");
        exit(2);
    }
    unsigned frames = (unsigned)(input->count / channels);
    float *samples = malloc(input->count * sizeof *samples);
    for (size_t i = 0; i < input->count; i++) samples[i] = (float)input->items[i].number / 32768.0f;

    dialogue_dsp_t dsp;
    dialogue_dsp_init(&dsp, rate, channels, centre->kind == NUL ? -1 : (int)centre->number);
    for (size_t i = 0; i < changes->count; i++) {
        const value_t *change = &changes->items[i];
        unsigned from = (unsigned)field(change, "atFrame")->number;
        unsigned until = i + 1 < changes->count ? (unsigned)field(&changes->items[i + 1], "atFrame")->number : frames;
        dialogue_setting_t setting = { boost_named(field(change, "voiceBoost")->string), field(change, "nightMode")->number != 0 };
        dialogue_dsp_process(&dsp, samples + (size_t)from * channels, until - from, setting);
    }

    int worst = 0;
    for (size_t i = 0; i < input->count; i++) {
        int off = abs(to_sample(samples[i]) - (int)output->items[i].number);
        if (off > worst) worst = off;
    }
    free(samples);
    return worst;
}

int main(int argc, char **argv) {
    if (argc != 2) {
        fprintf(stderr, "usage: vectors <dialogue-v2.json>\n");
        return 2;
    }
    FILE *file = fopen(argv[1], "rb");
    if (!file) {
        perror(argv[1]);
        return 2;
    }
    fseek(file, 0, SEEK_END);
    long size = ftell(file);
    rewind(file);
    char *text = malloc((size_t)size + 1);
    if (fread(text, 1, (size_t)size, file) != (size_t)size) {
        perror(argv[1]);
        return 2;
    }
    text[size] = 0;
    fclose(file);

    at = text;
    value_t vectors = parse();
    if (strcmp(field(&vectors, "format")->string, "yonto-dialogue-v2")) {
        fprintf(stderr, "dialogue-v2.json: not yonto-dialogue-v2\n");
        return 2;
    }
    int tolerance = (int)field(&vectors, "tolerance")->number;
    const value_t *cases = field(&vectors, "cases");
    int failed = 0;
    for (size_t i = 0; i < cases->count; i++) {
        int worst = run(&cases->items[i]);
        printf("%s: %s, off by at most %d steps\n", worst <= tolerance ? "ok" : "FAILED", field(&cases->items[i], "name")->string, worst);
        if (worst > tolerance) failed++;
    }
    if (cases->count < 8) {
        fprintf(stderr, "dialogue-v2.json: the cases are missing\n");
        return 2;
    }
    return failed ? 1 : 0;
}
