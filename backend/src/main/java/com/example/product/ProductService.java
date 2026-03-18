package com.example.product;

import org.springframework.stereotype.Service;
import java.util.List;

@Service
public class ProductService {

    private final ProductRepository repo;

    public ProductService(ProductRepository repo) {
        this.repo = repo;
    }

    public List<Product> findAll() {
        return repo.findAll();
    }

    public Product findById(Long id) {
        return repo.findById(id)
            .orElseThrow(() -> new ProductNotFoundException(id));
    }

    public Product save(Product product) {
        return repo.save(product);
    }

    public Product update(Long id, Product updated) {
        Product existing = findById(id);
        existing.setName(updated.getName());
        existing.setPrice(updated.getPrice());
        existing.setStock(updated.getStock());
        return repo.save(existing);
    }

    public void delete(Long id) {
        findById(id); // throws ProductNotFoundException if not found — one DB call, no race window
        repo.deleteById(id);
    }
}
