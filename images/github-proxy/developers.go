package main

import (
	"encoding/json"
	"os"
	"strings"
)

type Developer struct {
	Name   string `json:"name"`
	Email  string `json:"email"`
	GitHub string `json:"github"`
}

func readDevelopers(path string) ([]Developer, error) {
	b, err := os.ReadFile(path)
	if err != nil {
		return nil, err
	}
	var developers []Developer
	return developers, json.Unmarshal(b, &developers)
}

func developerByEmail(developers []Developer, email string) (Developer, bool) {
	for _, d := range developers {
		if strings.EqualFold(d.Email, email) {
			return d, true
		}
	}
	return Developer{}, false
}

func developerByName(developers []Developer, name string) (Developer, bool) {
	for _, d := range developers {
		if d.Name == name {
			return d, true
		}
	}
	return Developer{}, false
}
