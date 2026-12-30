# Exercise 1 — Pod Basics

```shell
kubectl create namespace exercise-01
kubectl run web --image=nginx:1.25 -n exercise-01 --labels="app=web,tier=frontend" --dry-run=client -o yaml > pod.yaml
vim pod.yaml
kubectl apply -f pod.yaml
```

# Exercise 2 — Multi-Container Pod (Sidecar)

```yaml
apiVersion: v1
kind: Pod
metadata:
  labels:
    run: app-with-sidecar
  name: app-with-sidecar
  namespace: exercise-02
spec:
  containers:
  - image: busybox
    name: app
    command: ['sh', '-c', 'while true; do date >> /var/log/app.log; sleep 5; done']
    volumeMounts:
      - name: data
        mountPath: /var/log
  initContainers:
  - image: busybox
    name: log-agent
    restartPolicy: Always
    command: ['sh', '-c', 'tail -f /var/log/app.log']
    volumeMounts:
      - name: data
        mountPath: /var/log
  volumes:
    - name: data
      emptyDir: {}
```

# Exercise 3 — ConfigMap + Secret Injection

```shell
k create namespace exercise-03
k config set-context --current --namespace=exercise-03
k create configmap app-config --from-literal=DB_HOST=mysql.default.svc --from-literal=LOG_LEVEL=debug
k create secret generic db-creds --from-literal=username=admin --from-literal=password=ckad2026
```

```yaml
apiVersion: v1
kind: Pod
metadata:
  labels:
    run: config-app
  name: config-app
spec:
  volumes:
    - name: secret-volume
      secret:
        secretName: db-creds
  containers:
  - image: nginx
    name: config-app
    envFrom:
      - configMapRef:
          name: app-config
    volumeMounts:
      - name: secret-volume
        readOnly: true
        mountPath: /etc/db-creds
    resources: {}
  dnsPolicy: ClusterFirst
  restartPolicy: Always
status: {}
```

# Exercise 4 — RBAC (Role + RoleBinding + ServiceAccount)

```shell
k create serviceaccount app-sa
k create role pod-manager --verb=get,list,watch,create --resource=pods -n exercise-04
k create rolebinding app-sa-binding --role=pod-manager --serviceaccount=exercise-04:app-sa -n exercise-04
```

# Exercise 5 — NetworkPolicy

```shell
k run frontend --image=nginx --labels='role=frontend'
k run api --image=nginx --labels='role=api'
k run db --image=nginx --labels='role=db'
```

```yaml
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: api-policy
  namespace: exercise-05
spec:
  podSelector:
    matchLabels:
      role: api
  policyTypes:
  - Ingress
  - Egress
  ingress:
  - from:
    - podSelector:
        matchLabels:
          role: frontend
    ports:
    - protocol: TCP
      port: 80
  egress:
  - to:
    - podSelector:
        matchLabels:
          role: db
    ports:
    - protocol: TCP
      port: 5432
  - to:
    - namespaceSelector: {}
    ports:
    - protocol: UDP
      port: 53
```

# Exercise 6 — Deployment + Rolling Update + Rollback

```shell
k create namespace exercise-06
k config set-context --current --namespace=exercise-06
k create deployment webapp --image=nginx:1.24 --replicas=4 --dry-run=client -o yaml > pod.yaml
k apply -f pod.yaml
k set image deployments/webapp nginx=nginx:1.25
k rollout status deployment/webapp
k describe deployment webapp
k rollout undo deployment/webapp
k describe deployment webapp
```

```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  labels:
    app: webapp
  name: webapp
spec:
  replicas: 4
  selector:
    matchLabels:
      app: webapp
  strategy:
   type: RollingUpdate
   rollingUpdate:
     maxSurge: 1
     maxUnavailable: 0
  template:
    metadata:
      labels:
        app: webapp
    spec:
      containers:
      - image: nginx:1.24
        name: nginx
        resources: {}
status: {}
```

# Exercise 7 — Helm

```shell
kubectl create namespace exercise-07
helm install myredis bitnami/redis -n exercise-07
k config set-context --current --namespace=exercise-07
k get pods
helm upgrade myredis bitnami/redis -n exercise-07 --set replica.replicaCount=3
helm history myredis -n exercise-07
helm rollback myredis 1 -n exercise-07
helm uninstall myredis -n exercise-07
```

# Exercise 8 — Probes (Liveness, Readiness, Startup)

```shell
k create namespace exercise-08
k config set-context --current --namespace=exercise-08
k run probe-test --image=nginx --dry-run=client -o yaml > pod.yaml
k get pod/probe-test
```

```yaml
apiVersion: v1
kind: Pod
metadata:
  labels:
    run: probe-test
  name: probe-test
spec:
  containers:
  - image: nginx
    name: probe-test
    resources: {}
    livenessProbe:
      httpGet:
        path: /
        port: 80
      periodSeconds: 10
    startupProbe:
      httpGet:
        path: /
        port: 80
      failureThreshold: 30
      periodSeconds: 10
    readinessProbe:
      tcpSocket:
        port: 80
      periodSeconds: 5
      initialDelaySeconds: 5
  dnsPolicy: ClusterFirst
  restartPolicy: Always
status: {}
```

# Exercise 9 — Ingress + Gateway API

```shell
k create deployment shop --image=nginx -n exercise-09
k expose deployment shop --port=80 --name=shop-svc -n exercise-09
k create deployment cart --image=nginx -n exercise-09
k expose deployment cart --port=80 --name=cart-svc -n exercise-09
k create ingress store-ingress --rule=store.example.com/shop=shop-svc:80 --rule=store.example.com/cart=cart-svc:80
```

```yaml
apiVersion: gateway.networking.k8s.io/v1
kind: HTTPRoute
metadata:
  name: example-httproute
spec:
  parentRefs:
  - name: example-gateway
  hostnames:
  - store.example.com
  rules:
  - matches:
    - path:
        type: PathPrefix
        value: /shop
    backendRefs:
    - name: shop-svc
      port: 8080
  - matches:
    - path:
        type: PathPrefix
        value: /cart
    backendRefs:
    - name: cart-svc
      port: 8080
```

```shell
k apply -f httproute.yaml
k apply -f https://github.com/kubernetes-sigs/gateway-api/releases/latest/download/standard-install.yaml
```

# Exercise 10 — SecurityContext + PVC

```shell
k run locked-down --image=nginx --dry-run=client -o yaml > pod.yaml
k apply -f pod.yaml
```

```yaml
apiVersion: v1
kind: Pod
metadata:
  name: locked-down
  namespace: exercise-10
spec:
  securityContext:
    runAsUser: 1000
    runAsGroup: 3000
    fsGroup: 2000
  containers:
  - name: nginx
    image: nginx
    volumeMounts:
    - mountPath: /var/cache/nginx
      name: cache
    - mountPath: /var/run
      name: run
    securityContext:
      allowPrivilegeEscalation: false
      readOnlyRootFilesystem: true
      capabilities:
        drop: ["ALL"]
    resources: {}
  dnsPolicy: ClusterFirst
  restartPolicy: Always
  volumes:
  - name: cache
    emptyDir: {}
  - name: run
    emptyDir: {}
status: {}
```

```yaml
apiVersion: v1
kind: Pod
metadata:
  name: writer
  namespace: exercise-10
spec:
  containers:
  - image: busybox
    command: ['sleep', '3600']
    name: writer
    volumeMounts:
    - mountPath: "/data"
      name: pvc
    resources: {}
  volumes:
    - name: pvc
      persistentVolumeClaim:
        claimName: pvc
  dnsPolicy: ClusterFirst
  restartPolicy: Always
status: {}
---
apiVersion: v1
kind: PersistentVolumeClaim
metadata:
  name: pvc
  namespace: exercise-10
spec:
  accessModes:
    - ReadWriteOnce
  resources:
    requests:
      storage: 256Mi
```

# Exercise 11 — StatefulSet

```shell
k create service clusterip db-headless --tcp=5432:5432 --namespace=exercise-11 --clusterip=None --dry-run=client -o yaml > service.yaml
k create secret generic db-secret --from-literal=POSTGRES_PASSWORD=exam123 --dry-run=client -o yaml >> service.yaml
```

```yaml
apiVersion: v1
kind: Service
metadata:
  labels:
    app: db-headless
  name: db-headless
  namespace: exercise-11
spec:
  clusterIP: None
  ports:
  - name: 5432-5432
    port: 5432
    protocol: TCP
    targetPort: 5432
  selector:
    app: db
  type: ClusterIP
status:
  loadBalancer: {}
---
apiVersion: apps/v1
kind: StatefulSet
metadata:
  name: db
  namespace: exercise-11
spec:
  selector:
    matchLabels:
      app: db
  serviceName: db-headless
  replicas: 3
  template:
    metadata:
      labels:
        app: db
    spec:
      containers:
      - name: db
        image: postgres:16-alpine
        ports:
        - containerPort: 80
          name: web
        volumeMounts:
        - name: volume-claim
          mountPath: /var/lib/postgresql/data
        env:
        - name: POSTGRES_PASSWORD
          valueFrom:
            secretKeyRef:
              name: db-secret
              key: POSTGRES_PASSWORD
  volumeClaimTemplates:
  - metadata:
      name: volume-claim
    spec:
      accessModes: 
        - ReadWriteOnce
      resources:
        requests:
          storage: 1Gi
---
apiVersion: v1
data:
  POSTGRES_PASSWORD: ZXhhbTEyMw==
kind: Secret
metadata:
  name: db-secret
  namespace: exercise-11
```

# Exercise 12 — DaemonSet

```yaml
apiVersion: apps/v1
kind: DaemonSet
metadata:
  name: log-collector
  namespace: exercise-12
spec:
  selector:
    matchLabels:
      app: log-collector
  template:
    metadata:
      labels:
        app: log-collector
    spec:
      containers:
      - name: log-collector
        image: fluentd:v1.16-1
        resources:
          limits:
            cpu: 100m
            memory: 128Mi
          requests:
            cpu: 50m
            memory: 64Mi
        volumeMounts:
        - name: varlog
          mountPath: /var/log
          readOnly: true
      volumes:
      - name: varlog
        hostPath:
          path: /var/log
          type: Directory
```

# Exercise 13 — Init Containers

```shell
k apply -f pod.yaml
k create service clusterip db-svc --tcp=5432:5432 --namespace=exercise-13
```

```yaml
apiVersion: v1
kind: Pod
metadata:
  name: web-app
  namespace: exercise-13
spec:
  initContainers:
  - name: wait-for-db
    image: busybox
    command: ["sh", "-c", "until nslookup db-svc.exercise-13.svc.cluster.local; do echo waiting for db-svc; sleep 2; done"]
  containers:
  - name: app
    image: nginx
```

```yaml
apiVersion: v1
kind: Pod
metadata:
  name: multi-init
  namespace: exercise-13
spec:
  initContainers:
  - name: init-config
    image: busybox
    command: ["sh", "-c", "echo CONFIG_READY=true > /work/config.txt"]
    volumeMounts:
    - name: workdir
      mountPath: /work
  - name: init-schema
    image: busybox
    command: ["sh", "-c", "echo SCHEMA_READY=true >> /work/config.txt"]
    volumeMounts:
    - name: workdir
      mountPath: /work
  containers:
  - name: app
    image: busybox
    command: ["sh", "-c", "cat /work/config.txt && sleep 3600"]
    volumeMounts:
    - name: workdir
      mountPath: /work
  volumes:
  - name: workdir
    emptyDir: {}
```
