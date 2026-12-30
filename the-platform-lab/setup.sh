#!/bin/bash

kind get clusters
kind create cluster --config kind-config.yaml

kubectl cluster-info --context kind-ckad-practice
kubectl get nodes

echo "when done:"
echo "kind delete cluster --name ckad-practice"
