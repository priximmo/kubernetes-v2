kubectl create cm rng --dry-run=client -o yaml > c-rng.yml

kubectl create deploy rng --image priximmo/rng:v1.1.0 --dry-run=client -o yaml > d-rng.yml


## RNG mount

### Configmap


```
data:
  config.yml: |
    port: 8081
    sleep_duration: 2
```


```
    spec:
      containers:
      - image: priximmo/rng:v1.1.0
        name: rng
        volumeMounts:
        - name: rng-config
          mountPath: /config.yml
          subPath: config.yml

      volumes:
        - name: rng-config
          configMap:
            name: rng
            items:
              - key: config.yml
                path: config.yml

