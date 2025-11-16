ARG MODEL=large-v3-turbo-q5_0

FROM alpine:3.19 AS build

ARG VERSION=v1.8.2
ARG MODEL

RUN apk add --no-cache build-base cmake wget

WORKDIR /src
RUN wget -qO- https://github.com/ggml-org/whisper.cpp/archive/refs/tags/$VERSION.tar.gz | tar xz --strip=1
RUN cmake -B build && cmake --build build -j --config Release
RUN ./models/download-ggml-model.sh $MODEL


FROM alpine:3.19

ARG MODEL
ENV MODEL=${MODEL}

RUN apk add --no-cache libstdc++ libgomp

COPY --from=build /src/models/ggml-$MODEL.bin /models/
COPY --from=build /src/build/bin/whisper-server /usr/local/bin/whisper
COPY --from=build /src/build/src/libwhisper.so.1 /usr/local/lib/
COPY --from=build /src/build/ggml/src/libggml*.so /usr/local/lib/

ENV LD_LIBRARY_PATH=/usr/local/lib

EXPOSE 8080

CMD /usr/local/bin/whisper --model /models/ggml-$MODEL.bin --threads 4 --language auto --host 0.0.0.0 --port 8080 --print-progress
