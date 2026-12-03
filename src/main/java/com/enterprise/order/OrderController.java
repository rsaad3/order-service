package com.enterprise.order;

import org.springframework.web.bind.annotation.*;
import java.math.BigDecimal;
import java.util.Map;

@RestController
@RequestMapping("/api/orders")
public class OrderController {

    @GetMapping("/health")
    public Map<String, String> health() {
        return Map.of(
                "service", "order-service",
                "status", "UP"
        );
    }

    @GetMapping("/{id}")
    public OrderResponse getOrder(
            @PathVariable String id) {

        return new OrderResponse(
                id,
                "CREATED",
                new BigDecimal("125.50")
        );
    }

    public record OrderResponse(
            String orderId,
            String status,
            BigDecimal total
    ) {}
}