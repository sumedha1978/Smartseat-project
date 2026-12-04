
package com.example.demo.service;

import org.springframework.stereotype.Service;
import org.springframework.web.client.RestTemplate;
import org.springframework.http.*;

import java.util.Map;

@Service
public class MLService {

    public String getPrediction(int strokeCount) {

        RestTemplate restTemplate = new RestTemplate();

        String url = "http://172.25.10.167:5001/predict";

        HttpHeaders headers = new HttpHeaders();
        headers.setContentType(MediaType.APPLICATION_JSON);

        Map<String, Integer> body =
                Map.of("stroke_count", strokeCount);

        HttpEntity<Map<String, Integer>> request =
                new HttpEntity<>(body, headers);

        ResponseEntity<String> response =
                restTemplate.postForEntity(url, request, String.class);

        return response.getBody();
    }
}
